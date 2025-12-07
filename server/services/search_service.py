import asyncio
import json
import logging
import re
from typing import AsyncGenerator, Dict, List, Optional, Any
from urllib.parse import urlparse, urljoin
import aiohttp
import google.generativeai as genai
from tavily import TavilyClient
import os
from dotenv import load_dotenv

load_dotenv()

logger = logging.getLogger(__name__)

class SearchService:
    async def _run_blocking(self, func, *args, **kwargs):
        """Run a blocking function in a thread pool executor."""
        loop = asyncio.get_event_loop()
        return await loop.run_in_executor(None, lambda: func(*args, **kwargs))
    def __init__(self):
        # Initialize API clients
        self.tavily_client = TavilyClient(api_key=os.getenv("TAVILY_API_KEY"))
        genai.configure(api_key=os.getenv("GEMINI_API_KEY"))
        self.gemini_model = genai.GenerativeModel('gemini-2.0-flash')
        
        # Session for HTTP requests
        self.session: Optional[aiohttp.ClientSession] = None

    async def _search_web(self, query: str) -> Dict[str, Any]:
        """Search the web using Tavily API (run in executor to avoid blocking)."""
        try:
            response = await self._run_blocking(
                self.tavily_client.search,
                query=query,
                search_depth="advanced",
                max_results=8,  # Reduced to match app.py
                include_answer=False,
                include_raw_content=False,  # Changed to match app.py
                include_images=True  # Added to match app.py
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

    async def _search_images(self, query: str, source_results: Optional[List[Dict]] = None) -> List[Dict[str, Any]]:
        """Simplified image search like app.py - returns list of image maps"""
        try:
            # Just use the images from the main search like app.py does
            search_results = await self._search_web(query)
            raw_images = search_results.get('images', [])
            
            images = []
            seen_urls = set()
            
            for img_url in raw_images[:20]:  # Limit to 20 images
                if not img_url or not isinstance(img_url, str):
                    continue
                    
                url = img_url.strip()
                if url in seen_urls or not self._is_valid_image_url(url):
                    continue
                    
                seen_urls.add(url)
                domain = self._extract_domain(url)
                
                images.append({
                    "url": url,
                    "title": f"Image related to {query}",
                    "source": domain or "unknown"
                })
            
            return images
        except Exception as e:
            logger.error(f"Image search error: {e}")
            return []

    async def _generate_steps(self, query: str, answer_text: str) -> List[str]:
        """Generate 3-5 step-by-step breakdowns using Gemini (run blocking)."""
        try:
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

        # fallback
        return [
            "1. Performed web search to collect reliable sources.",
            "2. Extracted key facts and corroborated across multiple sources.",
            "3. Synthesized findings and formed a concise answer.",
        ]
    
    async def get_session(self) -> aiohttp.ClientSession:
        """Get or create HTTP session"""
        if self.session is None or self.session.closed:
            self.session = aiohttp.ClientSession(
                timeout=aiohttp.ClientTimeout(total=30)
            )
        return self.session
    
    async def close_session(self):
        """Close HTTP session"""
        if self.session and not self.session.closed:
            await self.session.close()
    
    async def process_query(self, query: str) -> AsyncGenerator[Dict[str, Any], None]:
        """Process a query and yield streaming results"""
        try:
            # Step 1: Search the web
            yield {
                "type": "steps",
                "data": {
                    "steps": [{
                        "id": "search",
                        "status": "processing",
                        "description": f"Searching for: {query}",
                        "progress": 0
                    }]
                }
            }
            
            await asyncio.sleep(0.1)  # Small delay for UI smoothness
            
            # Perform web search
            search_results = await self._search_web(query)
            
            yield {
                "type": "steps",
                "data": {
                    "steps": [{
                        "id": "search",
                        "status": "completed",
                        "description": f"Found {len(search_results.get('results', []))} sources",
                        "progress": 100
                    }]
                }
            }
            
            # Step 2: Extract and process sources
            yield {
                "type": "steps",
                "data": {
                    "steps": [
                        {
                            "id": "search",
                            "status": "completed",
                            "description": f"Found {len(search_results.get('results', []))} sources",
                            "progress": 100
                        },
                        {
                            "id": "sort",
                            "status": "processing",
                            "description": "Processing and ranking sources",
                            "progress": 0
                        }
                    ]
                }
            }
            
            # Process sources
            sources = await self._process_sources(search_results.get('results', []))
            
            yield {
                "type": "sources",
                "data": {"sources": sources}
            }
            
            yield {
                "type": "steps",
                "data": {
                    "steps": [
                        {
                            "id": "search",
                            "status": "completed",
                            "description": f"Found {len(search_results.get('results', []))} sources",
                            "progress": 100
                        },
                        {
                            "id": "sort",
                            "status": "completed",
                            "description": "Sources processed and ranked",
                            "progress": 100
                        }
                    ]
                }
            }
            
            # Step 3: Search for images
            yield {
                "type": "steps",
                "data": {
                    "steps": [
                        {
                            "id": "search",
                            "status": "completed",
                            "description": f"Found {len(search_results.get('results', []))} sources",
                            "progress": 100
                        },
                        {
                            "id": "sort",
                            "status": "completed",
                            "description": "Sources processed and ranked",
                            "progress": 100
                        },
                        {
                            "id": "images",
                            "status": "processing",
                            "description": "Finding relevant images",
                            "progress": 0
                        }
                    ]
                }
            }
            
            # Search for images
            images = await self._search_images(query)
            
            yield {
                "type": "images",
                "data": {"images": images}
            }
            
            yield {
                "type": "steps",
                "data": {
                    "steps": [
                        {
                            "id": "search",
                            "status": "completed",
                            "description": f"Found {len(search_results.get('results', []))} sources",
                            "progress": 100
                        },
                        {
                            "id": "sort",
                            "status": "completed",
                            "description": "Sources processed and ranked",
                            "progress": 100
                        },
                        {
                            "id": "images",
                            "status": "completed",
                            "description": f"Found {len(images)} images",
                            "progress": 100
                        }
                    ]
                }
            }
            
            # Step 4: Generate answer
            yield {
                "type": "steps",
                "data": {
                    "steps": [
                        {
                            "id": "search",
                            "status": "completed",
                            "description": f"Found {len(search_results.get('results', []))} sources",
                            "progress": 100
                        },
                        {
                            "id": "sort",
                            "status": "completed",
                            "description": "Sources processed and ranked",
                            "progress": 100
                        },
                        {
                            "id": "images",
                            "status": "completed",
                            "description": f"Found {len(images)} images",
                            "progress": 100
                        },
                        {
                            "id": "generate",
                            "status": "processing",
                            "description": "Generating comprehensive answer",
                            "progress": 0
                        }
                    ]
                }
            }
            
            # Generate streaming answer
            async for token in self._generate_answer(query, sources):
                yield {
                    "type": "answer_token",
                    "data": {"token": token}
                }
            
            # Generate related questions
            related_questions = await self._generate_related_questions(query)
            
            yield {
                "type": "steps",
                "data": {
                    "steps": [
                        {
                            "id": "search",
                            "status": "completed",
                            "description": f"Found {len(search_results.get('results', []))} sources",
                            "progress": 100
                        },
                        {
                            "id": "sort",
                            "status": "completed",
                            "description": "Sources processed and ranked",
                            "progress": 100
                        },
                        {
                            "id": "images",
                            "status": "completed",
                            "description": f"Found {len(images)} images",
                            "progress": 100
                        },
                        {
                            "id": "generate",
                            "status": "completed",
                            "description": "Answer generated successfully",
                            "progress": 100
                        }
                    ]
                }
            }
            
            # Final completion event
            yield {
                "type": "answer_complete",
                "data": {
                    "related_questions": related_questions,
                    "total_sources": len(sources),
                    "total_images": len(images)
                }
            }
            
        except Exception as e:
            logger.error(f"Error in process_query: {e}")
            yield {
                "type": "error",
                "data": {"message": f"An error occurred: {str(e)}"}
            }
    
    async def _process_sources(self, search_results: List[Dict]) -> List[Dict[str, Any]]:
        """Process and format search results into sources (include content & published_date)."""
        sources = []
        for result in search_results[:9]:  # Limit like Perplexity
            try:
                url = result.get('url', '') or result.get('link', '')
                domain = self._extract_domain(url)
                content = result.get('raw_content') or result.get('content') or result.get('snippet') or ''
                published_date = result.get('published_date') or result.get('publishedAt') or None

                source = {
                    "title": result.get('title', 'Untitled'),
                    "url": url,
                    "domain": domain,
                    "content": content,
                    "snippet": (content[:200] + "...") if content else "",
                    "published_date": published_date,
                    "icon": domain[0].upper() if domain else "S"
                }
                sources.append(source)
            except Exception as e:
                logger.error(f"Error processing source: {e}")
                continue
        return sources
    
    async def _generate_answer(self, query: str, sources: List[Dict]) -> AsyncGenerator[str, None]:
        """Generate streaming answer using Gemini"""
        try:
            # Prepare context from sources
            context = self._prepare_context(sources)
            
            prompt = f"""You are an expert research assistant tasked with providing comprehensive, well-structured answers based on reliable sources.
            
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
            
            Provide your comprehensive answer below:"""
            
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
                        # Split text into smaller chunks for smoother streaming
                        words = chunk.text.split(' ')
                        for i in range(0, len(words), 3):  # Send 3 words at a time
                            word_chunk = ' '.join(words[i:i+3])
                            if i > 0:
                                word_chunk = ' ' + word_chunk
                            yield word_chunk
                            await asyncio.sleep(0.05)  # Small delay for streaming effect
                            
            except Exception as e:
                logger.error(f"Gemini API error: {e}")
                # Fallback answer
                fallback_answer = self._generate_fallback_answer(query, sources)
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
    
    async def _generate_related_questions(self, query: str) -> List[str]:
        """Generate related questions"""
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
                return questions[:4]  # Limit to 4 questions
            
        except Exception as e:
            logger.error(f"Related questions generation error: {e}")
        
        # Fallback related questions
        return [
            f"What are the latest developments about {query}?",
            f"What is the background of {query}?",
            f"What are the key facts about {query}?"
        ]
    
    def _prepare_context(self, sources: List[Dict]) -> str:
        """Prepare context string from sources"""
        context_parts = []
        for i, source in enumerate(sources[:5], 1):  # Use top 5 sources
            title = source.get('title', 'Untitled')
            snippet = source.get('snippet', '')
            url = source.get('url', '')
            
            context_parts.append(f"""
                Source {i}:
                Title: {title}
                URL: {url}
                Content: {snippet}
                """)
        
        return '\n'.join(context_parts)
    
    def _generate_fallback_answer(self, query: str, sources: List[Dict]) -> str:
        """Generate a simple fallback answer when AI generation fails"""
        if not sources:
            return f"I couldn't find specific information about '{query}' in my search results. Please try a different query or check back later."
        
        # Create a simple answer from the first few sources
        answer_parts = [f"Based on my search results for '{query}':\n"]
        
        for i, source in enumerate(sources[:3], 1):
            title = source.get('title', 'Untitled')
            snippet = source.get('snippet', '')
            if snippet:
                answer_parts.append(f"\n**{title}:**\n{snippet}")
        
        answer_parts.append(f"\n\nI found {len(sources)} relevant sources for more detailed information.")
        
        return ''.join(answer_parts)
    
    def _extract_domain(self, url: str) -> str:
        """Extract domain from URL"""
        try:
            parsed = urlparse(url)
            domain = parsed.netloc
            # Remove www. prefix
            if domain.startswith('www.'):
                domain = domain[4:]
            return domain
        except:
            return ""
    
    def _is_valid_image_url(self, url: str) -> bool:
        """Check if URL is likely a valid image"""
        if not url:
            return False
        
        # Check for common image extensions
        image_extensions = ['.jpg', '.jpeg', '.png', '.gif', '.webp', '.svg', '.bmp']
        url_lower = url.lower()
        
        # Check extension
        if any(url_lower.endswith(ext) for ext in image_extensions):
            return True
        
        # Check for image-related URL patterns
        if any(keyword in url_lower for keyword in ['image', 'img', 'photo', 'picture']):
            return True
        
        return False
    
    def _extract_image_urls_from_content(self, content: str) -> List[str]:
        """Extract image URLs from content using multiple patterns"""
        urls = []
        
        # Pattern 1: Standard image URLs
        url_pattern = r'https?://[^\s<>"\']+\.(?:jpg|jpeg|png|gif|webp|svg|bmp)(?:\?[^\s<>"\']*)?'
        urls.extend(re.findall(url_pattern, content, re.IGNORECASE))
        
        # Pattern 2: URLs with image keywords
        image_keyword_pattern = r'https?://[^\s<>"\']*(?:image|img|photo|picture|media)[^\s<>"\']*'
        urls.extend(re.findall(image_keyword_pattern, content, re.IGNORECASE))
        
        # Pattern 3: Wikipedia/Wikimedia image URLs
        wiki_pattern = r'https?://upload\.wikimedia\.org/[^\s<>"\']+|https?://commons\.wikimedia\.org/[^\s<>"\']+\.(?:jpg|jpeg|png|gif|webp)'
        urls.extend(re.findall(wiki_pattern, content, re.IGNORECASE))
        
        # Remove duplicates and validate
        unique_urls = list(set(urls))
        valid_urls = [url for url in unique_urls if self._is_valid_image_url(url)]
        
        return valid_urls[:10]  # Return max 10 URLs
    
    def _is_valid_image_url(self, url: str) -> bool:
        """Enhanced validation for image URLs"""
        if not url or len(url) < 10:
            return False
        
        # Skip data URLs and very long URLs
        if url.startswith('data:') or len(url) > 500:
            return False
        
        url_lower = url.lower()
        
        # Check for image extensions
        image_extensions = ['.jpg', '.jpeg', '.png', '.gif', '.webp', '.svg', '.bmp', '.tiff']
        if any(url_lower.endswith(ext) for ext in image_extensions):
            return True
        
        # Check for image-related keywords in URL
        image_keywords = ['image', 'img', 'photo', 'picture', 'media', 'upload', 'static']
        if any(keyword in url_lower for keyword in image_keywords):
            return True
        
        # Check for known image hosting domains
        image_domains = ['wikimedia.org', 'unsplash.com', 'pexels.com', 'pixabay.com', 'gettyimages.com']
        parsed_url = urlparse(url)
        domain = parsed_url.netloc.lower()
        if any(img_domain in domain for img_domain in image_domains):
            return True
        
        return False

    async def cleanup(self):
        """Cleanup resources"""
        await self.close_session()