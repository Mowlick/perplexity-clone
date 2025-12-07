import re
import html
import asyncio
import logging
from typing import List, Dict, Any, Optional
from urllib.parse import urlparse, urljoin
import aiohttp

logger = logging.getLogger(__name__)

class TextProcessor:
    """Text processing utilities"""
    
    @staticmethod
    def clean_text(text: str) -> str:
        """Clean and normalize text"""
        if not text:
            return ""
        
        # Remove HTML entities
        text = html.unescape(text)
        
        # Remove extra whitespace
        text = re.sub(r'\s+', ' ', text)
        
        # Remove special characters but keep basic punctuation
        text = re.sub(r'[^\w\s\.\,\!\?\-\:\;\(\)]', '', text)
        
        return text.strip()
    
    @staticmethod
    def extract_sentences(text: str, max_sentences: int = 3) -> str:
        """Extract first N sentences from text"""
        if not text:
            return ""
        
        # Split by sentence endings
        sentences = re.split(r'[.!?]+', text)
        
        # Clean and filter sentences
        clean_sentences = []
        for sentence in sentences[:max_sentences]:
            sentence = sentence.strip()
            if len(sentence) > 10:  # Minimum sentence length
                clean_sentences.append(sentence)
        
        result = '. '.join(clean_sentences)
        if result and not result.endswith('.'):
            result += '.'
            
        return result
    
    @staticmethod
    def truncate_text(text: str, max_length: int = 200) -> str:
        """Truncate text to maximum length"""
        if not text or len(text) <= max_length:
            return text
        
        # Try to cut at word boundary
        if max_length > 10:
            truncated = text[:max_length-3]
            last_space = truncated.rfind(' ')
            if last_space > max_length // 2:
                return truncated[:last_space] + "..."
        
        return text[:max_length-3] + "..."

class URLProcessor:
    """URL processing utilities"""
    
    @staticmethod
    def normalize_url(url: str) -> str:
        """Normalize URL format"""
        if not url:
            return ""
        
        # Add protocol if missing
        if not url.startswith(('http://', 'https://')):
            url = 'https://' + url
        
        return url
    
    @staticmethod
    def extract_domain(url: str) -> str:
        """Extract clean domain from URL"""
        try:
            parsed = urlparse(url)
            domain = parsed.netloc.lower()
            
            # Remove www. prefix
            if domain.startswith('www.'):
                domain = domain[4:]
            
            # Remove port if present
            if ':' in domain:
                domain = domain.split(':')[0]
                
            return domain
        except:
            return ""
    
    @staticmethod
    def is_valid_url(url: str) -> bool:
        """Check if URL is valid"""
        try:
            result = urlparse(url)
            return all([result.scheme, result.netloc])
        except:
            return False

class SourceRanker:
    """Source ranking and filtering utilities"""
    
    # Domain authority weights (higher = more trustworthy)
    DOMAIN_WEIGHTS = {
        'wikipedia.org': 10,
        'britannica.com': 9,
        'gov': 9,
        'edu': 8,
        'org': 7,
        'reuters.com': 8,
        'bbc.com': 8,
        'cnn.com': 7,
        'nytimes.com': 8,
        'washingtonpost.com': 8,
        'theguardian.com': 7,
        'economist.com': 8,
        'nature.com': 9,
        'sciencemag.org': 9,
        'ncbi.nlm.nih.gov': 9,
    }
    
    @classmethod
    def rank_sources(cls, sources: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
        """Rank sources by relevance and authority"""
        def calculate_score(source: Dict[str, Any]) -> float:
            score = 0.0
            
            domain = source.get('domain', '').lower()
            title = source.get('title', '').lower()
            snippet = source.get('snippet', '').lower()
            
            # Domain authority score
            for domain_key, weight in cls.DOMAIN_WEIGHTS.items():
                if domain_key in domain:
                    score += weight
                    break
            else:
                # Default score for unknown domains
                if domain.endswith('.gov'):
                    score += 8
                elif domain.endswith('.edu'):
                    score += 7
                elif domain.endswith('.org'):
                    score += 6
                else:
                    score += 3
            
            # Content quality indicators
            if len(title) > 20:  # Substantial title
                score += 1
            if len(snippet) > 100:  # Substantial content
                score += 1
            
            # Freshness bonus (if we had date info)
            # This could be enhanced with actual publication dates
            
            return score
        
        # Sort by score (descending)
        ranked_sources = sorted(sources, key=calculate_score, reverse=True)
        return ranked_sources

class StreamingHelper:
    """Utilities for streaming responses"""
    
    @staticmethod
    async def stream_text(text: str, words_per_chunk: int = 3, delay: float = 0.05):
        """Stream text word by word with specified chunking"""
        if not text:
            return
        
        words = text.split()
        for i in range(0, len(words), words_per_chunk):
            chunk = ' '.join(words[i:i + words_per_chunk])
            if i > 0:
                chunk = ' ' + chunk
            yield chunk
            await asyncio.sleep(delay)
    
    @staticmethod
    def chunk_content(content: str, chunk_size: int = 500) -> List[str]:
        """Split content into chunks for processing"""
        if not content:
            return []
        
        # Split by sentences first
        sentences = re.split(r'[.!?]+', content)
        
        chunks = []
        current_chunk = ""
        
        for sentence in sentences:
            sentence = sentence.strip()
            if not sentence:
                continue
                
            # If adding this sentence would exceed chunk size, start new chunk
            if len(current_chunk) + len(sentence) > chunk_size and current_chunk:
                chunks.append(current_chunk.strip())
                current_chunk = sentence
            else:
                if current_chunk:
                    current_chunk += ". " + sentence
                else:
                    current_chunk = sentence
        
        # Add remaining chunk
        if current_chunk.strip():
            chunks.append(current_chunk.strip())
        
        return chunks

async def fetch_url_content(url: str, session: aiohttp.ClientSession) -> Optional[str]:
    """Fetch content from URL with error handling"""
    try:
        async with session.get(url, timeout=aiohttp.ClientTimeout(total=10)) as response:
            if response.status == 200:
                content = await response.text()
                return content[:5000]  # Limit content size
    except Exception as e:
        logger.error(f"Error fetching URL {url}: {e}")
    
    return None