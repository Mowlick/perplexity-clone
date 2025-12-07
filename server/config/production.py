"""
Production configuration for Perplexity Clone Backend
"""
import os
from pathlib import Path

# Logging configuration for production
LOGGING_CONFIG = {
    "version": 1,
    "disable_existing_loggers": False,
    "formatters": {
        "default": {
            "format": "%(asctime)s - %(name)s - %(levelname)s - %(message)s",
        },
        "detailed": {
            "format": "%(asctime)s - %(name)s - %(levelname)s - %(pathname)s:%(lineno)d - %(message)s",
        },
    },
    "handlers": {
        "default": {
            "formatter": "default",
            "class": "logging.StreamHandler",
            "stream": "ext://sys.stdout",
        },
        "file": {
            "formatter": "detailed",
            "class": "logging.handlers.RotatingFileHandler",
            "filename": "logs/app.log",
            "maxBytes": 10485760,  # 10MB
            "backupCount": 5,
        },
        "error_file": {
            "formatter": "detailed",
            "class": "logging.handlers.RotatingFileHandler",
            "filename": "logs/error.log",
            "maxBytes": 10485760,  # 10MB
            "backupCount": 5,
            "level": "ERROR",
        },
    },
    "loggers": {
        "": {  # root logger
            "handlers": ["default", "file", "error_file"],
            "level": "INFO",
            "propagate": False,
        },
        "uvicorn.access": {
            "handlers": ["file"],
            "level": "INFO",
            "propagate": False,
        },
    },
}

# Security settings for production
SECURITY_HEADERS = {
    "X-Content-Type-Options": "nosniff",
    "X-Frame-Options": "DENY",
    "X-XSS-Protection": "1; mode=block",
    "Strict-Transport-Security": "max-age=31536000; includeSubDomains",
    "Referrer-Policy": "strict-origin-when-cross-origin",
    "Content-Security-Policy": "default-src 'self'",
}

# Rate limiting for production
PRODUCTION_RATE_LIMITS = {
    "requests_per_minute": 30,
    "burst_limit": 50,
    "cooldown_period": 300,  # 5 minutes
}

# Cache configuration
CACHE_CONFIG = {
    "ttl": 3600,  # 1 hour
    "max_entries": 1000,
    "cleanup_interval": 600,  # 10 minutes
}

# API timeouts and limits
API_LIMITS = {
    "max_query_length": 1000,
    "max_response_tokens": 2048,
    "request_timeout": 30,
    "websocket_timeout": 60,
    "max_concurrent_requests": 100,
}