from html.parser import HTMLParser
from urllib.parse import parse_qs, urlparse
import httpx

class _DuckDuckGoParser(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.items = []
        self.current = None
        self.capture = None
        self.last_item = None

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        classes = attrs.get("class", "").split()
        if tag == "a" and "result__a" in classes:
            self.current = {"title": "", "url": attrs.get("href", ""), "snippet": ""}
            self.capture = "title"
        elif self.last_item is not None and "result__snippet" in classes:
            self.capture = "snippet"

    def handle_endtag(self, tag):
        if tag == "a" and self.capture == "title" and self.current is not None:
            self.capture = None
            self.items.append(self.current)
            self.last_item = self.current
            self.current = None
        elif self.capture == "snippet" and tag in ("a", "div", "td"):
            self.capture = None

    def handle_data(self, data):
        if self.capture == "title" and self.current is not None:
            self.current["title"] += data
        elif self.capture == "snippet" and self.last_item is not None:
            self.last_item["snippet"] += data

def _clean_url(value: str) -> str:
    if value.startswith("//"):
        value = "https:" + value
    parsed = urlparse(value)
    if parsed.netloc.endswith("duckduckgo.com") and parsed.path == "/l/":
        value = parse_qs(parsed.query).get("uddg", [value])[0]
        parsed = urlparse(value)
    if parsed.scheme not in ("http", "https") or not parsed.netloc:
        return ""
    return value

async def search_web(query: str, limit: int = 5) -> list[dict[str, str]]:
    query = " ".join(query.split())[:300]
    if not query:
        return []
    headers = {"User-Agent": "Mozilla/5.0 (compatible; NexaAI/1.0)"}
    async with httpx.AsyncClient(timeout=9.0, follow_redirects=True, headers=headers) as client:
        response = await client.get("https://html.duckduckgo.com/html/", params={"q": query})
        response.raise_for_status()
    parser = _DuckDuckGoParser()
    parser.feed(response.text)
    results = []
    seen = set()
    for item in parser.items:
        url = _clean_url(item["url"])
        title = " ".join(item["title"].split())
        snippet = " ".join(item["snippet"].split())
        if url and title and url not in seen:
            seen.add(url)
            results.append({"title": title[:240], "url": url, "snippet": snippet[:500]})
        if len(results) >= max(1, min(limit, 8)):
            break
    return results
