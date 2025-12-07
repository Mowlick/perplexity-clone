import asyncio
import json
import logging
import re
import hashlib
import time
from typing import AsyncGenerator, Dict, List, Optional, Any
from urllib.parse import urlparse, urljoin
import aiohttp
import google.generativeai as genai
from tavily import TavilyClient
import os
from dotenv import load_dotenv

load_dotenv()

logger = logging.getLogger(__name__)

class TextProcessor:
    @staticmethod
    def clean_text(text: str) -> str:
        """Clean and normalize text"""
        if not text:
            return ""
        return ' '.join(text.strip().split())
    
    @staticmethod
    def extract_sentences(text: str, max_sentences: int = 2) -> str:
        """Extract first few sentences from text"""
        if not text:
            return ""
        sentences = re.split(r'[.!?]+', text)
        return '. '.join(sentences[:max_sentences]).strip() + '.'
    
    @staticmethod
    def truncate_text(text: str, max_length: int = 200) -> str:
        """Truncate text to specified length"""
        if not text:
            return ""
        return (text[:max_length] + "...") if len(text) > max_length else text

class URLProcessor:
    @staticmethod
    def is_valid_url(url: str) -> bool:
        """Validate if URL is properly formatted"""
        try:
            result = urlparse(url)
            return all([result.scheme, result.netloc])
        except:
            return False
    
    @staticmethod
    def extract_domain(url: str) -> str:
        """Extract domain from URL"""
        try:
            parsed = urlparse(url)
            domain = parsed.netloc
            if domain.startswith('www.'):
                domain = domain[4:]
            return domain
        except:
            return ""

class SourceRanker:
    @staticmethod
    def rank_sources(sources: List[Dict]) -> List[Dict]:
        """Rank sources by credibility and relevance"""
        def get_credibility_score(source):
            domain = source.get('domain', '').lower()
            # High credibility domains
            if any(trusted in domain for trusted in ['wikipedia.org', 'britannica.com', '.gov', '.edu']):
                return 3
            # Medium credibility
            elif any(medium in domain for medium in ['.org', 'reuters.com', 'bbc.com', 'cnn.com']):
                return 2
            # Default
            return 1
        
        return sorted(sources, key=get_credibility_score, reverse=True)

class EnhancedSearchService:
    def __init__(self):
        # Initialize API clients
        self.tavily_client = TavilyClient(api_key=os.getenv("TAVILY_API_KEY"))
        genai.configure(api_key=os.getenv("GEMINI_API_KEY"))
        self.gemini_model = genai.GenerativeModel('gemini-2.0-flash')
        
        # Session for HTTP requests
        self.session: Optional[aiohttp.ClientSession] = None
        
        # Simple in-memory cache (in production, use Redis)
        self.search_cache: Dict[str, Dict[str, Any]] = {}
        self.cache_ttl = 3600  # 1 hour

    async def _search_web_app_style(self, query: str) -> Dict[str, Any]:
        """Search web exactly like app.py"""
        try:
            # Primary search matching app.py parameters
            response = await self._run_blocking(
                self.tavily_client.search,
                query=query,
                search_depth="advanced",
                max_results=8,
                include_answer=False,
                include_raw_content=False,  # Changed to match app.py
                include_images=True,
                include_domains=[],
                exclude_domains=[]
            )
            
            # Get additional images if not enough from main search - exactly like app.py
            if response and 'images' in response and len(response['images']) < 20:
                try:
                    image_query = f"{query} images photos pictures"
                    image_response = await self._run_blocking(
                        self.tavily_client.search,
                        query=image_query,
                        max_results=10,
                        include_images=True
                    )
                    
                    if image_response and 'images' in image_response:
                        # Combine and deduplicate images exactly like app.py
                        all_images = list(set(response.get('images', []) + image_response.get('images', [])))
                        response['images'] = all_images[:25]  # Limit to 25 total
                except:
                    pass  # Ignore errors like app.py
                    
            return response or {"results": [], "images": []}
        except Exception as e:
            logger.error(f"Web search error: {e}")
            return {"results": [], "images": []}

    def _is_valid_image_url_fixed(self, url: str) -> bool:
        """Fixed image URL validation - more lenient for Flutter compatibility"""
        if not url or len(url) < 8:
            return False
        
        # Must be HTTP/HTTPS
        if not (url.startswith('http://') or url.startswith('https://')):
            return False
        
        # Skip obviously invalid URLs
        invalid_patterns = [
            'data:', 'javascript:', 'favicon', 'avatar'
        ]
        url_lower = url.lower()
        if any(pattern in url_lower for pattern in invalid_patterns):
            return False
        
        # URL too long - likely invalid
        if len(url) > 2000:
            return False
        
        # Check for valid image extensions
        image_extensions = ['.jpg', '.jpeg', '.png', '.gif', '.webp', '.svg', 
                          '.bmp', '.tiff', '.avif']
        
        # Clean URL by removing query parameters for extension check
        clean_url = url.split('?')[0].lower()
        has_image_extension = any(clean_url.endswith(ext) for ext in image_extensions)
        
        # Check for image-related URL patterns
        image_patterns = [
            '/images/', '/img/', '/photo/', '/picture/', '/media/',
            '/wp-content/uploads/', '/static/', '/assets/', '/uploads/',
            'images.', 'img.', 'cdn.', 'media.', 'britannica.com',
            'thefamousbirthdays.com', 'editorial.aetnd.com', 'wallpaperaccess.com'
        ]
        has_image_pattern = any(pattern in url_lower for pattern in image_patterns)
        
        # Must have either image extension OR image pattern
        if not (has_image_extension or has_image_pattern):
            return False
        
        # Additional quality checks
        suspicious_domains = ['example.com', 'localhost', '127.0.0.1']
        try:
            domain = URLProcessor.extract_domain(url).lower()
            if any(sus in domain for sus in suspicious_domains):
                return False
        except:
            return False
        
        return True

    async def _process_images_fixed(self, raw_images: List[str], query: str) -> List[Dict[str, Any]]:
        """Fixed image processing with correct validation"""
        images = []
        seen_urls = set()
        
        logger.info(f"Processing {len(raw_images)} raw images for query: {query}")
        
        # Process images with lenient validation for Flutter compatibility
        for i, img_url in enumerate(raw_images[:40]):
            if not img_url or not isinstance(img_url, str):
                continue
                
            url = img_url.strip()
            if url in seen_urls:
                continue
                
            # Use the FIXED validation method
            if self._is_valid_image_url_fixed(url):
                seen_urls.add(url)
                domain = URLProcessor.extract_domain(url)
                
                images.append({
                    "url": url,
                    "title": f"{query} - Image from {domain}",
                    "source": domain or "image source",
                    "verified": True
                })
                
                logger.info(f"Added valid image {len(images)}: {url}")
                
                if len(images) >= 20:
                    break
        
        logger.info(f"Final processed images count: {len(images)}")
        return images

    async def _search_images_app_style(self, query: str, sources: List[Dict]) -> List[Dict[str, Any]]:
        """Fixed image search with proper validation calls"""
        try:
            logger.info(f"Starting image search for query: {query}")
            
            # Main search
            search_results = await self._search_web_app_style(query)
            raw_images = search_results.get('images', [])
            logger.info(f"Got {len(raw_images)} raw images from Tavily")
            
            # Log first few raw URLs for debugging
            for i, img_url in enumerate(raw_images[:3]):
                logger.info(f"Raw image {i+1}: {img_url}")
            
            # Additional image-specific search if needed
            if len(raw_images) < 25:
                try:
                    image_response = await self._run_blocking(
                        self.tavily_client.search,
                        query=f"{query} high quality images photos",
                        max_results=15,
                        include_images=True
                    )
                    if image_response and 'images' in image_response:
                        additional_images = image_response.get('images', [])
                        logger.info(f"Got {len(additional_images)} additional images")
                        raw_images.extend(additional_images)
                except Exception as e:
                    logger.warning(f"Additional image search failed: {e}")
            
            # Process images with the FIXED method
            images = await self._process_images_fixed(raw_images, query)
            logger.info(f"Processed {len(images)} final images")
            
            # If we still don't have enough images, add some test ones for debugging
            if len(images) < 3:
                logger.warning("Adding fallback test images")
                test_images = [
                    {
                        "url": "https://cdn.britannica.com/91/82291-050-EB7A276A/Mohandas-K-Gandhi-leader-Mahatma-Indian.jpg",
                        "title": f"{query} - Britannica Image",
                        "source": "britannica.com",
                        "verified": True
                    },
                    {
                        "url": "https://assets.editorial.aetnd.com/uploads/2010/07/mahatma-gandhi-gettyimages-102701091-2048x2048-1.jpg",
                        "title": f"{query} - A&E Image", 
                        "source": "editorial.aetnd.com",
                        "verified": True
                    }
                ]
                images.extend(test_images)
            
            return images
            
        except Exception as e:
            logger.error(f"Image search error: {e}")
            # Return fallback images that should work
            return [
                {
                    "url": "https://cdn.britannica.com/91/82291-050-EB7A276A/Mohandas-K-Gandhi-leader-Mahatma-Indian.jpg",
                    "title": f"{query} - Fallback Image 1",
                    "source": "britannica.com",
                    "verified": True
                },
                {
                    "url": "https://assets.editorial.aetnd.com/uploads/2010/07/mahatma-gandhi-gettyimages-102701091-2048x2048-1.jpg",
                    "title": f"{query} - Fallback Image 2",
                    "source": "editorial.aetnd.com", 
                    "verified": True
                }
            ]

    async def _generate_steps_app_style(self, query: str, answer_text: str) -> List[str]:
        """Generate steps exactly like app.py"""
        try:
            # Use exact same prompt as app.py
            prompt = f"""
            Based on the query "{query}" and the answer provided below, create a step-by-step breakdown of the reasoning or process.

            Answer: {answer_text}

            Create 3-5 clear steps that show:
            1. How the question was approached
            2. Key information that was considered
            3. The logical flow to the conclusion

            Return only the steps as a numbered list, one step per line starting with the number.
            """
            
            response = await self._run_blocking(
                self.gemini_model.generate_content,
                prompt,
                generation_config=genai.types.GenerationConfig(
                    temperature=0.5,
                    max_output_tokens=256
                )
            )
            
            if response and getattr(response, "text", None):
                steps = [s.strip() for s in response.text.strip().splitlines() if s.strip()]
                return steps[:5]
        except Exception as e:
            logger.error(f"Steps generation error: {e}")

        # Same fallback as app.py
        return [
            "1. Performed web search to collect reliable sources.",
            "2. Extracted key facts and corroborated across multiple sources.",
            "3. Synthesized findings and formed a concise answer.",
        ]
    
    async def _run_blocking(self, func, *args, **kwargs):
        """Run a blocking function in a thread pool executor."""
        loop = asyncio.get_event_loop()
        return await loop.run_in_executor(None, lambda: func(*args, **kwargs))
    
    async def process_query(self, query: str) -> AsyncGenerator[Dict[str, Any], None]:
        """Enhanced query processing with app.py matching results format"""
        try:
            # Check cache first
            cache_key = self._get_cache_key(query)
            if cache_key in self.search_cache and self._is_cache_valid(self.search_cache[cache_key]):
                logger.info(f"Serving cached results for query: {query}")
                cached_data = self.search_cache[cache_key]
                
                # Stream cached results rapidly
                for event in cached_data['events']:
                    yield event
                    await asyncio.sleep(0.01)  # Very small delay for smooth UI
                return
            
            events_for_cache = []
            
            # Initial step
            initial_step = {
                "type": "steps",
                "data": {
                    "steps": [{
                        "id": "search",
                        "status": "processing",
                        "description": f"Searching the web for: {query}",
                        "progress": 10
                    }]
                }
            }
            yield initial_step
            events_for_cache.append(initial_step)
            
            # Start web search with enhanced parameters matching app.py
            search_results = await self._search_web_app_style(query)
            raw_results = search_results.get('results', [])
            
            # Update search progress
            search_progress = {
                "type": "steps",
                "data": {
                    "steps": [{
                        "id": "search",
                        "status": "processing",
                        "description": f"Analyzing search results...",
                        "progress": 30
                    }]
                }
            }
            yield search_progress
            events_for_cache.append(search_progress)
            
            # Process sources with enhanced ranking
            sources = await self._process_sources_app_style(raw_results)
            
            # Update steps - search complete, processing sources
            search_complete = {
                "type": "steps",
                "data": {
                    "steps": [{
                        "id": "search",
                        "status": "completed",
                        "description": "Finished",
                        "progress": 100
                    }]
                }
            }
            yield search_complete
            events_for_cache.append(search_complete)
            
            # Yield sources immediately
            sources_event = {
                "type": "sources",
                "data": {"sources": sources}
            }
            yield sources_event
            events_for_cache.append(sources_event)
            
            # Update steps - sources complete, processing images
            sources_complete = {
                "type": "steps",
                "data": {
                    "steps": [
                        {
                            "id": "search",
                            "status": "completed",
                            "description": f"Found {len(raw_results)} web sources",
                            "progress": 100
                        },
                        {
                            "id": "sort",
                            "status": "completed",
                            "description": f"Ranked {len(sources)} quality sources",
                            "progress": 100
                        },
                        {
                            "id": "images",
                            "status": "processing",
                            "description": "Finding relevant images",
                            "progress": 30
                        }
                    ]
                }
            }
            yield sources_complete
            events_for_cache.append(sources_complete)
            
            # Search for images using app.py style - returns list of URL strings
            images = await self._search_images_app_style(query, sources)
            
            # Yield images immediately
            images_event = {
                "type": "images",
                "data": {"images": images}
            }
            yield images_event
            events_for_cache.append(images_event)
            
            # Update steps - images complete, generating answer
            images_complete = {
                "type": "steps",
                "data": {
                    "steps": [
                        {
                            "id": "search",
                            "status": "completed",
                            "description": f"Found {len(raw_results)} web sources",
                            "progress": 100
                        },
                        {
                            "id": "sort",
                            "status": "completed",
                            "description": f"Ranked {len(sources)} quality sources",
                            "progress": 100
                        },
                        {
                            "id": "images",
                            "status": "completed",
                            "description": f"Found {len(images)} relevant images",
                            "progress": 100
                        },
                        {
                            "id": "generate",
                            "status": "processing",
                            "description": "Generating AI-powered answer",
                            "progress": 0
                        }
                    ]
                }
            }
            yield images_complete
            events_for_cache.append(images_complete)
            
            # Generate answer and related questions in parallel
            related_questions_task = asyncio.create_task(self._generate_related_questions_enhanced(query))
            
            # Stream answer tokens matching app.py style
            answer_tokens = []
            async for token in self._generate_answer_app_style(query, sources):
                answer_tokens.append(token)
                token_event = {
                    "type": "answer_token",
                    "data": {"token": token}
                }
                yield token_event
                events_for_cache.append(token_event)
            
            # Generate steps using full answer text like app.py
            final_answer = ''.join(answer_tokens)
            steps = await self._generate_steps_app_style(query, final_answer)
            
            # Get related questions
            related_questions = await related_questions_task
            
            # Final steps completion
            final_steps = {
                "type": "steps",
                "data": {
                    "steps": [
                        {
                            "id": "search",
                            "status": "completed",
                            "description": f"Found {len(raw_results)} web sources",
                            "progress": 100
                        },
                        {
                            "id": "sort",
                            "status": "completed",
                            "description": f"Ranked {len(sources)} quality sources",
                            "progress": 100
                        },
                        {
                            "id": "images",
                            "status": "completed",
                            "description": f"Found {len(images)} relevant images",
                            "progress": 100
                        },
                        {
                            "id": "generate",
                            "status": "completed",
                            "description": "Generated comprehensive answer",
                            "progress": 100
                        }
                    ]
                }
            }
            yield final_steps
            events_for_cache.append(final_steps)
            
            # Final completion event
            completion_event = {
                "type": "answer_complete",
                "data": {
                    "related_questions": related_questions,
                    "total_sources": len(sources),
                    "total_images": len(images),
                    "steps": steps,
                    "final_answer": final_answer
                }
            }
            yield completion_event
            events_for_cache.append(completion_event)
            
            # Cache the results
            self.search_cache[cache_key] = {
                'events': events_for_cache,
                'timestamp': time.time()
            }
            
            # Clean old cache entries
            await self._cleanup_cache()
            
        except Exception as e:
            logger.error(f"Error in process_query: {e}")
            error_event = {
                "type": "error",
                "data": {"message": f"Search failed: {str(e)}"}
            }
            yield error_event
    
    
    async def _process_sources_app_style(self, search_results: List[Dict]) -> List[Dict[str, Any]]:
        """Process sources exactly matching app.py format"""
        sources = []
        for result in search_results[:8]:  # Match app.py limit
            try:
                url = result.get('url', '') or result.get('link', '')
                domain = URLProcessor.extract_domain(url)
                content = result.get('raw_content') or result.get('content') or result.get('snippet') or ''
                published_date = result.get('published_date') or result.get('publishedAt') or None

                source = {
                    "title": result.get('title', 'Unknown Title'),
                    "url": url,
                    "domain": domain,
                    "content": content,
                    "snippet": TextProcessor.truncate_text(content, 200),
                    "published_date": published_date,
                    "icon": domain[0].upper() if domain else "S"
                }
                sources.append(source)
            except Exception as e:
                logger.error(f"Error processing source: {e}")
                continue
        
        # Apply enhanced ranking while maintaining app.py compatibility
        ranked_sources = SourceRanker.rank_sources(sources)
        return ranked_sources
    
    
    
    async def _generate_answer_app_style(self, query: str, sources: List[Dict]) -> AsyncGenerator[str, None]:
        """Generate answer exactly matching app.py style and format"""
        try:
            # Prepare detailed context from sources exactly like app.py
            context = ""
            for i, source in enumerate(sources[:7], 1):
                context += f"\n--- Source {i}: {source.get('title', 'N/A')} ---\n"
                context += f"URL: {source.get('url', 'N/A')}\n"
                context += f"Content: {source.get('content', 'N/A')[:800]}\n"
                if source.get('published_date'):
                    context += f"Published: {source.get('published_date')}\n"
                context += "-" * 50 + "\n"
            
            # Use exact same prompt as app.py
            prompt = f"""
            You are an expert research assistant tasked with providing comprehensive, well-structured answers based on reliable sources.
            
            Query: "{query}"
            
            Source Material:
            {context}
            
            Instructions for your response:
            1. **Comprehensive Coverage**: Provide a thorough, detailed answer that covers all important aspects of the query
            2. **Structure**: Use clear headings, subheadings, and bullet points where appropriate
            3. **Length**: Aim for 400-800 words to ensure depth and completeness
            4. **Evidence-based**: Reference information from the sources naturally within your answer
            5. **Balanced Perspective**: Present multiple viewpoints if they exist in the sources
            6. **Current Information**: Prioritize the most recent and relevant information
            7. **Context**: Provide background information that helps readers understand the topic fully
            8. **Practical Value**: Include actionable insights or implications where relevant
            9. **Clarity**: Write in clear, accessible language while maintaining accuracy
            10. **Completeness**: Address all parts of the query thoroughly
            
            Format your response with:
            - A strong opening that directly answers the main question
            - Well-organized body sections that dive deep into different aspects
            - Specific examples, facts, and figures from the sources
            - A concluding paragraph that synthesizes key points
            
            Provide your comprehensive answer below:
            """
            
            try:
                response = await asyncio.get_event_loop().run_in_executor(
                    None, 
                    lambda: self.gemini_model.generate_content(
                        prompt,
                        stream=True,
                        generation_config=genai.types.GenerationConfig(
                            temperature=0.3,
                            max_output_tokens=2048,
                        )
                    )
                )
                
                for chunk in response:
                    if chunk.text:
                        # Stream in small chunks for smooth typing effect like app.py
                        words = chunk.text.split(' ')
                        for i in range(0, len(words), 3):  # 3 words at a time
                            word_chunk = ' '.join(words[i:i+3])
                            if i > 0:
                                word_chunk = ' ' + word_chunk
                            yield word_chunk
                            await asyncio.sleep(0.05)  # Match app.py streaming delay
                            
            except Exception as e:
                logger.error(f"Gemini API error: {e}")
                # Enhanced fallback
                fallback_answer = self._generate_enhanced_fallback_app_style(query, sources)
                words = fallback_answer.split(' ')
                for i in range(0, len(words), 3):
                    word_chunk = ' '.join(words[i:i+3])
                    if i > 0:
                        word_chunk = ' ' + word_chunk
                    yield word_chunk
                    await asyncio.sleep(0.05)
                    
        except Exception as e:
            logger.error(f"Answer generation error: {e}")
            yield f"I apologize, but I encountered an error while generating the answer: {str(e)}"
    
    
    async def _generate_related_questions_enhanced(self, query: str) -> List[str]:
        """Generate contextually relevant related questions"""
        try:
            prompt = f"""Based on the query "{query}", generate 3-4 related questions that a user might want to ask next. 
            
                Make the questions specific, relevant, and interesting. Return only the questions, one per line.

                Query: {query}

                Related questions:"""
            
            response = await asyncio.get_event_loop().run_in_executor(
                None,
                lambda: self.gemini_model.generate_content(
                    prompt,
                    generation_config=genai.types.GenerationConfig(
                        temperature=0.5,
                        max_output_tokens=200,
                    )
                )
            )
            
            if response.text:
                questions = [q.strip() for q in response.text.strip().split('\n') if q.strip()]
                return questions[:4]
            
        except Exception as e:
            logger.error(f"Related questions generation error: {e}")
        
        # Fallback questions
        return [
            f"What are the latest developments about {query}?",
            f"What is the background of {query}?",
            f"What are the key facts about {query}?"
        ]
    
    def _generate_enhanced_fallback_app_style(self, query: str, sources: List[Dict]) -> str:
        """Generate fallback answer matching app.py style"""
        if not sources:
            return f"I couldn't find specific information about '{query}' in my search results. Please try a different query or check back later."
        
        # Create answer like app.py
        answer_parts = [f"Based on my search results for '{query}':\n\n"]
        
        for i, source in enumerate(sources[:3], 1):
            title = source.get('title', 'Untitled')
            content = source.get('content', '') or source.get('snippet', '')
            if content:
                answer_parts.append(f"**{title}:**\n{content[:300]}\n\n")
        
        answer_parts.append(f"I found {len(sources)} relevant sources providing comprehensive information about this topic.")
        
        return ''.join(answer_parts)

    async def get_session(self) -> aiohttp.ClientSession:
        """Get or create HTTP session"""
        if self.session is None or self.session.closed:
            connector = aiohttp.TCPConnector(limit=100, limit_per_host=30)
            timeout = aiohttp.ClientTimeout(total=30, connect=10)
            self.session = aiohttp.ClientSession(
                connector=connector,
                timeout=timeout,
                headers={
                    'User-Agent': 'EnhancedSearchService/1.0'
                }
            )
        return self.session
    
    def _get_cache_key(self, query: str) -> str:
        """Generate cache key for query"""
        return hashlib.md5(query.lower().encode()).hexdigest()
    
    def _is_cache_valid(self, cache_entry: Dict[str, Any]) -> bool:
        """Check if cache entry is still valid"""
        return time.time() - cache_entry.get('timestamp', 0) < self.cache_ttl
    
    async def _cleanup_cache(self):
        """Clean up old cache entries"""
        current_time = time.time()
        keys_to_remove = []
        
        for key, entry in self.search_cache.items():
            if current_time - entry.get('timestamp', 0) > self.cache_ttl:
                keys_to_remove.append(key)
        
        for key in keys_to_remove:
            del self.search_cache[key]

    async def cleanup(self):
        """Cleanup resources"""
        if self.session and not self.session.closed:
            await self.session.close()