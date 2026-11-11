import hashlib
import json
import os
import tempfile
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor

BASE_URL = "https://www.sefaria.org/api"
USER_AGENT = "siddur-text-importer/1.0"
CONCURRENCY = 3
DEFAULT_CACHE_DIR = os.environ.get(
    "SEFARIA_CACHE_DIR", os.path.join(tempfile.gettempdir(), "sefaria_cache")
)


class SefariaNotFound(Exception):
    pass


def encode(value):
    return urllib.parse.quote(value, safe="")


class SefariaClient:
    def __init__(self, cache_dir=DEFAULT_CACHE_DIR, offline=False):
        self.cache_dir = cache_dir
        self.offline = offline
        self.lock = threading.Lock()
        self.last_request = 0.0
        os.makedirs(cache_dir, exist_ok=True)

    def cache_path(self, url):
        digest = hashlib.sha256(url.encode("utf-8")).hexdigest()[:32]
        return os.path.join(self.cache_dir, digest + ".json")

    def get(self, url):
        path = self.cache_path(url)
        if os.path.exists(path):
            with open(path, encoding="utf-8") as handle:
                cached = json.load(handle)
            if cached.get("status") == 404:
                raise SefariaNotFound(url)
            return cached["body"]
        if self.offline:
            raise RuntimeError("not cached and offline: " + url)
        body, status = self.fetch(url)
        with open(path + ".tmp", "w", encoding="utf-8") as handle:
            json.dump({"url": url, "status": status, "body": body}, handle, ensure_ascii=False)
        os.replace(path + ".tmp", path)
        if status == 404:
            raise SefariaNotFound(url)
        return body

    def fetch(self, url):
        for attempt in range(5):
            with self.lock:
                wait = self.last_request + 0.15 - time.monotonic()
                if wait > 0:
                    time.sleep(wait)
                self.last_request = time.monotonic()
            request = urllib.request.Request(
                url, headers={"Accept": "application/json", "User-Agent": USER_AGENT}
            )
            try:
                with urllib.request.urlopen(request, timeout=60) as response:
                    return json.loads(response.read().decode("utf-8")), response.status
            except urllib.error.HTTPError as error:
                if error.code == 404:
                    return None, 404
                if error.code in (429, 500, 502, 503, 504) and attempt < 4:
                    time.sleep(2 ** attempt * 2)
                    continue
                raise
            except (urllib.error.URLError, TimeoutError):
                if attempt < 4:
                    time.sleep(2 ** attempt * 2)
                    continue
                raise
        raise RuntimeError("gave up on " + url)

    def index(self, title):
        return self.get(BASE_URL + "/v2/index/" + encode(title))["schema"]

    def versions(self, title):
        return self.get(BASE_URL + "/texts/versions/" + encode(title))

    def leaf_text(self, ref, translation_selector="translation"):
        url = (
            BASE_URL
            + "/v3/texts/"
            + encode(ref)
            + "?version=source&return_format=strip_only_footnotes"
        )
        if translation_selector:
            url += "&version=" + encode(translation_selector)
        return self.get(url)

    def leaf_texts(self, refs, translation_selector="translation"):
        def load(ref):
            try:
                return ref, self.leaf_text(ref, translation_selector)
            except SefariaNotFound:
                return ref, None

        with ThreadPoolExecutor(max_workers=CONCURRENCY) as pool:
            return dict(pool.map(load, refs))


def find_node(root, ref):
    node = root
    for part in ref.split(", ")[1:]:
        match = next(
            (child for child in node.get("nodes", []) if child.get("title", "").strip() == part.strip()),
            None,
        )
        if match is None:
            return None
        node = match
    return node


def collect_leaves(node, base_ref):
    children = node.get("nodes") or []
    if not children:
        return [{"ref": base_ref, "title": node.get("title", ""), "heTitle": node.get("heTitle", "")}]
    leaves = []
    for child in children:
        leaves.extend(collect_leaves(child, base_ref + ", " + child.get("title", "")))
    return leaves


def flatten(text):
    if text is None:
        return []
    if isinstance(text, str):
        return [text]
    if isinstance(text, list):
        result = []
        for item in text:
            result.extend(flatten(item))
        return result
    return []


def parse_leaf(body):
    versions = body.get("versions") or []
    source = next((v for v in versions if v.get("isSource") is True), None)
    if source is None:
        raise RuntimeError("no source version in " + body.get("ref", "?"))
    translation = next((v for v in versions if v.get("isSource") is False), None)
    hebrew = flatten(source.get("text"))
    translated = flatten(translation.get("text")) if translation else []
    return {
        "hebrew": hebrew,
        "translation": [translated[i] if i < len(translated) else None for i in range(len(hebrew))],
        "translationLength": len(translated),
        "source": version_meta(source),
        "translationVersion": version_meta(translation) if translation else None,
    }


def version_meta(version):
    return {
        "versionTitle": version.get("versionTitle", ""),
        "license": version.get("license", ""),
        "versionSource": version.get("versionSource", ""),
        "language": version.get("language", ""),
        "actualLanguage": version.get("actualLanguage", ""),
        "languageFamilyName": version.get("languageFamilyName", ""),
    }


def is_permissive_license(license_name):
    normalized = (license_name or "").strip().lower()
    return (
        normalized == "public domain"
        or normalized == "cc0"
        or (normalized.startswith("cc-by") and "nc" not in normalized)
    )
