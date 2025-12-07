#!/usr/bin/env python3
"""
Test script for Perplexity Clone Backend
"""
import asyncio
import aiohttp
import json
import websockets
import time
from typing import Dict, Any

class BackendTester:
    def __init__(self, base_url: str = "http://localhost:8000"):
        self.base_url = base_url
        self.ws_url = base_url.replace("http://", "ws://") + "/ws/chat"
    
    async def test_health_endpoint(self):
        """Test the health check endpoint"""
        print("🔍 Testing health endpoint...")
        try:
            async with aiohttp.ClientSession() as session:
                async with session.get(f"{self.base_url}/health") as response:
                    if response.status == 200:
                        data = await response.json()
                        print(f"✅ Health check passed: {data}")
                        return True
                    else:
                        print(f"❌ Health check failed with status: {response.status}")
                        return False
        except Exception as e:
            print(f"❌ Health check error: {e}")
            return False
    
    async def test_http_streaming(self, query: str = "Who is Narendra Modi?"):
        """Test HTTP streaming endpoint"""
        print(f"🔍 Testing HTTP streaming with query: '{query}'")
        try:
            async with aiohttp.ClientSession() as session:
                async with session.post(
                    f"{self.base_url}/api/query",
                    json={"question": query},
                    headers={"Accept": "text/event-stream"}
                ) as response:
                    if response.status == 200:
                        print("✅ HTTP streaming connection established")
                        
                        event_count = 0
                        async for line in response.content:
                            line = line.decode('utf-8').strip()
                            if line.startswith('data: '):
                                try:
                                    data = json.loads(line[6:])  # Remove 'data: ' prefix
                                    event_type = data.get('type', 'unknown')
                                    print(f"📨 Received event: {event_type}")
                                    event_count += 1
                                    
                                    # Stop after reasonable number of events for testing
                                    if event_count > 20:
                                        break
                                        
                                except json.JSONDecodeError:
                                    continue
                        
                        print(f"✅ HTTP streaming test completed ({event_count} events received)")
                        return True
                    else:
                        print(f"❌ HTTP streaming failed with status: {response.status}")
                        return False
                        
        except Exception as e:
            print(f"❌ HTTP streaming error: {e}")
            return False
    
    async def test_websocket(self, query: str = "Who is Narendra Modi?"):
        """Test WebSocket endpoint"""
        print(f"🔍 Testing WebSocket with query: '{query}'")
        try:
            async with websockets.connect(self.ws_url) as websocket:
                print("✅ WebSocket connection established")
                
                # Send query
                message = {"query": query}
                await websocket.send(json.dumps(message))
                print(f"📤 Sent query: {query}")
                
                # Receive responses
                event_count = 0
                timeout = 30  # 30 seconds timeout
                start_time = time.time()
                
                while time.time() - start_time < timeout:
                    try:
                        # Wait for message with timeout
                        message = await asyncio.wait_for(websocket.recv(), timeout=5.0)
                        data = json.loads(message)
                        event_type = data.get('type', 'unknown')
                        print(f"📨 Received WebSocket event: {event_type}")
                        event_count += 1
                        
                        # Check for completion
                        if event_type == 'answer_complete':
                            print("✅ WebSocket streaming completed successfully")
                            break
                            
                        # Stop if we get too many events (safety)
                        if event_count > 50:
                            print("⚠️ Stopping test due to too many events")
                            break
                            
                    except asyncio.TimeoutError:
                        print("⏰ WebSocket receive timeout")
                        break
                
                print(f"✅ WebSocket test completed ({event_count} events received)")
                return True
                
        except Exception as e:
            print(f"❌ WebSocket error: {e}")
            return False
    
    async def test_error_handling(self):
        """Test error handling"""
        print("🔍 Testing error handling...")
        try:
            async with aiohttp.ClientSession() as session:
                # Test with invalid query
                async with session.post(
                    f"{self.base_url}/api/query",
                    json={"question": ""},  # Empty query
                    headers={"Accept": "text/event-stream"}
                ) as response:
                    if response.status in [400, 422]:  # Expected validation error
                        print("✅ Error handling works correctly")
                        return True
                    else:
                        print(f"⚠️ Unexpected response status: {response.status}")
                        return False
                        
        except Exception as e:
            print(f"❌ Error handling test failed: {e}")
            return False
    
    async def run_all_tests(self):
        """Run all tests"""
        print("🧪 Starting comprehensive backend tests...")
        print("=" * 60)
        
        tests = [
            ("Health Check", self.test_health_endpoint),
            ("HTTP Streaming", self.test_http_streaming),
            ("WebSocket", self.test_websocket),
            ("Error Handling", self.test_error_handling)
        ]
        
        results = {}
        
        for test_name, test_func in tests:
            print(f"\n🧪 Running {test_name} test...")
            try:
                result = await test_func()
                results[test_name] = result
                if result:
                    print(f"✅ {test_name} test PASSED")
                else:
                    print(f"❌ {test_name} test FAILED")
            except Exception as e:
                print(f"❌ {test_name} test ERROR: {e}")
                results[test_name] = False
        
        print("\n" + "=" * 60)
        print("📊 TEST RESULTS SUMMARY:")
        print("-" * 30)
        
        passed = sum(1 for result in results.values() if result)
        total = len(results)
        
        for test_name, result in results.items():
            status = "✅ PASS" if result else "❌ FAIL"
            print(f"{test_name:<20} {status}")
        
        print("-" * 30)
        print(f"Total: {passed}/{total} tests passed")
        
        if passed == total:
            print("🎉 All tests passed! Backend is working correctly.")
        else:
            print("⚠️ Some tests failed. Please check the logs above.")
        
        return passed == total

async def main():
    """Main test function"""
    # Check if server is running
    tester = BackendTester()
    
    print("Checking if server is running...")
    if not await tester.test_health_endpoint():
        print("\n❌ Server is not running!")
        print("Please start the server first:")
        print("python main.py")
        print("or")
        print("docker-compose up")
        return
    
    # Run comprehensive tests
    await tester.run_all_tests()

if __name__ == "__main__":
    asyncio.run(main())