#!/usr/bin/env python3
# -*- coding: utf-8 -*-
import sys
import os
import time
import socket
import logging
import hashlib
import json
import re
import threading
import statistics
from datetime import datetime, timedelta
from collections import defaultdict, deque, Counter
from typing import Dict, List, Optional, Tuple, Any, Deque
from urllib.parse import urlparse, parse_qs

CONFIG = {
    "version": "2.1",
    "log_file": "obscura_anti_http.log",
    "alert_threshold": 12,
    "scan_interval": 4.0,
    "max_connections_tracked": 8000,
    "beacon_window_seconds": 300,
    "beacon_min_hits": 6,
    "high_freq_threshold": 20,
    "large_post_bytes": 8192,
    "short_ua_len": 18,
    "enable_header_analysis": True,
    "enable_path_analysis": True,
    "enable_timing_analysis": True,
    "enable_local_port_scan": True,
    "privacy_mode": True,
}

SUSPICIOUS_UA_KEYWORDS = [
    "spyware", "tracker", "bot", "crawler", "monitor", "datacollector",
    "exfil", "beacon", "heartbeat", "http-spy", "webtracker", "surveillance",
    "keylogger", "screencapture", "remoteaccess", "stealer", "infostealer",
    "clipper", "miner", "backdoor", "trojan", "rootkit", "adware",
    "formgrabber", "webinject", "banker", "spyagent", "silentspy",
    "cookiestealer", "sessionhijack", "proxyspy", "netmonitor",
    "packet sniffer", "trafficlogger", "usertracker", "behaviortrack",
    "pixeltracker", "beaconbot", "c2agent", "commandchannel", "exfilbot",
    "telemetryagent", "diagtool", "remotelogger", "configfetcher"
]

TRACKER_DOMAIN_PATTERNS = [
    r"doubleclick\.net", r"google-analytics\.com", r"googlesyndication\.com",
    r"googleadservices\.com", r"googletagmanager\.com", r"adservice\.google\.",
    r"facebook\.net", r"connect\.facebook\.net", r"pixel\.facebook\.com",
    r"scorecardresearch\.com", r"quantserve\.com", r"adsrvr\.org",
    r"adnxs\.com", r"criteo\.(com|net)", r"rubiconproject\.com",
    r"pubmatic\.com", r"openx\.net", r"taboola\.com", r"outbrain\.com",
    r"adroll\.com", r"segment\.(io|com)", r"mixpanel\.com", r"amplitude\.com",
    r"hotjar\.com", r"fullstory\.com", r"optimizely\.com", r"appsflyer\.com",
    r"adjust\.com", r"branch\.io", r"kochava\.com", r"singular\.net",
    r"amazon-adsystem\.com", r"moatads\.com", r"serving-sys\.com",
    r"advertising\.com", r"adtech", r"bidswitch\.net", r"casalemedia\.com",
    r"mathtag\.com", r"rlcdn\.com", r"turn\.com", r"tapad\.com",
    r"teads\.tv", r"yieldmo\.com", r"zemanta\.com", r"sharethrough\.com"
]

SUSPICIOUS_PATH_PATTERNS = [
    r"/track(?:er)?(?:/|$|\?)", r"/beacon(?:/|$|\?)", r"/pixel(?:\.gif|\.png|/|$|\?)",
    r"/collect(?:/|$|\?)", r"/log(?:ging)?(?:/|$|\?)", r"/report(?:ing)?(?:/|$|\?)",
    r"/telemetry(?:/|$|\?)", r"/analytics(?:/|$|\?)", r"/metrics(?:/|$|\?)",
    r"/stats?(?:/|$|\?)", r"/hit(?:/|$|\?)", r"/pageview(?:/|$|\?)",
    r"/event(?:/|$|\?)", r"/impression(?:/|$|\?)", r"/click(?:/|$|\?)",
    r"/conversion(?:/|$|\?)", r"/attribution(?:/|$|\?)", r"/retarget(?:/|$|\?)",
    r"/sync(?:/|$|\?)", r"/match(?:/|$|\?)", r"/fingerprint(?:/|$|\?)",
    r"/exfil(?:/|$|\?)", r"/upload(?:/data)?(?:/|$|\?)", r"/c2(?:/|$|\?)",
    r"/cmd(?:/|$|\?)", r"/agent(?:/|$|\?)", r"/heartbeat(?:/|$|\?)",
    r"/1x1\.(?:gif|png)", r"/blank\.(?:gif|png)", r"/spacer\.(?:gif|png)",
    r"/__utm\.(?:gif|png)", r"/ga\.js", r"/gtm\.js", r"/gtag\.js",
    r"/fbevents\.js", r"/api/v[0-9]+/(?:track|collect|log|report|beacon)"
]

SPY_HEADER_NAMES = {
    "x-spy", "x-monitor", "x-track", "x-beacon", "x-agent-id", "x-device-id",
    "x-session-id", "x-client-id", "x-tracking-id", "x-analytics-id",
    "x-pixel-id", "x-campaign-id", "x-user-id", "x-visitor-id",
    "x-anonymous-id", "x-device-fingerprint", "x-request-id", "x-correlation-id"
}

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - OBSCURA - %(levelname)s - %(message)s",
    handlers=[
        logging.FileHandler(CONFIG["log_file"]),
        logging.StreamHandler(sys.stdout)
    ]
)
logger = logging.getLogger("ObscuraAntiHTTP")

class TimingWindow:
    def __init__(self, window_seconds: int = 300):
        self.window = window_seconds
        self.timestamps: Deque[float] = deque()
        self.lock = threading.Lock()

    def add(self, ts: Optional[float] = None):
        if ts is None:
            ts = time.time()
        with self.lock:
            self.timestamps.append(ts)
            self._trim(ts)

    def _trim(self, now: float):
        cutoff = now - self.window
        while self.timestamps and self.timestamps[0] < cutoff:
            self.timestamps.popleft()

    def count(self) -> int:
        with self.lock:
            self._trim(time.time())
            return len(self.timestamps)

    def intervals(self) -> List[float]:
        with self.lock:
            if len(self.timestamps) < 2:
                return []
            ts = list(self.timestamps)
            return [ts[i+1] - ts[i] for i in range(len(ts)-1)]

    def is_regular_beacon(self, min_hits: int = 6, max_cv: float = 0.25) -> bool:
        intervals = self.intervals()
        if len(intervals) < min_hits - 1:
            return False
        try:
            mean = statistics.mean(intervals)
            if mean <= 0:
                return False
            stdev = statistics.stdev(intervals) if len(intervals) > 1 else 0.0
            cv = stdev / mean
            return cv <= max_cv and mean < 120.0
        except statistics.StatisticsError:
            return False

class ConnectionRecord:
    def __init__(self, key: str):
        self.key = key
        self.first_seen = time.time()
        self.last_seen = time.time()
        self.count = 0
        self.suspicious = False
        self.reasons: List[str] = []
        self.methods: Counter = Counter()
        self.paths: Counter = Counter()
        self.user_agents: Counter = Counter()
        self.hosts: Counter = Counter()
        self.total_bytes = 0
        self.timing = TimingWindow(CONFIG["beacon_window_seconds"])
        self.scores: List[int] = []

    def update(self, event: dict, reasons: List[str], score: int):
        self.last_seen = time.time()
        self.count += 1
        self.methods[event.get("method", "UNKNOWN")] += 1
        self.paths[event.get("path", "/")] += 1
        self.user_agents[event.get("user_agent", "")] += 1
        self.hosts[event.get("host", "")] += 1
        self.total_bytes += event.get("content_length", 0)
        self.timing.add()
        self.scores.append(score)
        if reasons:
            self.suspicious = True
            for r in reasons:
                if r not in self.reasons:
                    self.reasons.append(r)

class ConnectionTracker:
    def __init__(self):
        self.connections: Dict[str, ConnectionRecord] = {}
        self.suspicious_count = 0
        self.total_events = 0
        self.domain_hits = defaultdict(int)
        self.ua_hits = defaultdict(int)
        self.path_hits = defaultdict(int)
        self.lock = threading.Lock()
        self.start_time = time.time()
        self.global_timing = TimingWindow(600)

    def _make_key(self, event: dict) -> str:
        return f"{event.get('src_ip','?')}:{event.get('dst_ip','?')}:{event.get('dst_port',0)}"

    def add_event(self, event: dict):
        with self.lock:
            self.total_events += 1
            self.global_timing.add()
            key = self._make_key(event)
            if key not in self.connections:
                self.connections[key] = ConnectionRecord(key)
            rec = self.connections[key]
            reasons, score = self._analyze(event, rec)
            rec.update(event, reasons, score)
            if reasons:
                self.suspicious_count += 1
                for r in reasons:
                    logger.warning(f"[ALERT] {key} -> {r}")
            if len(self.connections) > CONFIG["max_connections_tracked"]:
                self._evict_oldest()

    def _evict_oldest(self):
        if not self.connections:
            return
        oldest_key = min(self.connections.keys(), key=lambda k: self.connections[k].last_seen)
        del self.connections[oldest_key]

    def _analyze(self, event: dict, rec: ConnectionRecord) -> Tuple[List[str], int]:
        reasons = []
        score = 0
        ua = (event.get("user_agent") or "").lower()
        host = (event.get("host") or "").lower()
        path = (event.get("path") or "").lower()
        method = (event.get("method") or "").upper()
        content_length = event.get("content_length", 0)
        referer = event.get("referer") or ""

        for kw in SUSPICIOUS_UA_KEYWORDS:
            if kw in ua:
                reasons.append(f"Suspicious User-Agent keyword: {kw}")
                self.ua_hits[kw] += 1
                score += 22
                break

        for pat in TRACKER_DOMAIN_PATTERNS:
            if re.search(pat, host, re.IGNORECASE):
                reasons.append(f"Tracker domain match: {host}")
                self.domain_hits[host] += 1
                score += 18
                break

        for pat in SUSPICIOUS_PATH_PATTERNS:
            if re.search(pat, path, re.IGNORECASE):
                reasons.append(f"Suspicious path pattern matched")
                self.path_hits[path] += 1
                score += 14
                break

        if rec.timing.count() >= CONFIG["high_freq_threshold"]:
            reasons.append("High frequency communication in time window")
            score += 25

        if rec.timing.is_regular_beacon(CONFIG["beacon_min_hits"]):
            reasons.append("Regular beaconing pattern detected (low jitter)")
            score += 30

        if method not in ("GET", "POST", "HEAD", "OPTIONS") and method:
            reasons.append(f"Unusual HTTP method: {method}")
            score += 12

        if method == "POST" and content_length >= CONFIG["large_post_bytes"]:
            if not referer:
                reasons.append("Large POST without Referer - possible exfiltration")
                score += 28
            elif content_length > 50000:
                reasons.append("Very large POST body")
                score += 15

        if len(ua) < CONFIG["short_ua_len"] and ua:
            reasons.append("Extremely short User-Agent")
            score += 10

        if CONFIG["enable_header_analysis"] and "headers" in event:
            header_reasons = self._analyze_headers(event["headers"])
            reasons.extend(header_reasons)
            score += len(header_reasons) * 8

        if self._looks_like_dga(host):
            reasons.append("Possible DGA-style domain")
            score += 16

        return reasons, min(score, 100)

    def _analyze_headers(self, headers: dict) -> List[str]:
        findings = []
        if not headers:
            return findings
        lower_headers = {k.lower(): v for k, v in headers.items()}
        expected = ["accept", "accept-language", "accept-encoding"]
        missing = [h for h in expected if h not in lower_headers]
        if len(missing) >= 2:
            findings.append(f"Missing browser headers: {', '.join(missing)}")
        for sh in SPY_HEADER_NAMES:
            if sh in lower_headers:
                findings.append(f"Suspicious header: {sh}")
        accept = lower_headers.get("accept", "")
        ua = lower_headers.get("user-agent", "")
        if accept == "*/*" and len(ua) < 25:
            findings.append("Minimal Accept with short UA")
        cookie = lower_headers.get("cookie", "")
        if len(cookie) > 600:
            findings.append("Oversized Cookie header")
        return findings

    def _looks_like_dga(self, domain: str) -> bool:
        if not domain or len(domain) < 12:
            return False
        labels = domain.split(".")
        main = labels[0] if labels else domain
        if len(main) < 10:
            return False
        vowels = sum(1 for c in main if c in "aeiou")
        consonants = sum(1 for c in main if c.isalpha() and c not in "aeiou")
        if consonants == 0:
            return False
        ratio = consonants / (vowels + consonants)
        digit_ratio = sum(1 for c in main if c.isdigit()) / len(main)
        return ratio > 0.72 or digit_ratio > 0.35

    def get_report(self) -> dict:
        with self.lock:
            top_domains = dict(sorted(self.domain_hits.items(), key=lambda x: x[1], reverse=True)[:15])
            top_uas = dict(sorted(self.ua_hits.items(), key=lambda x: x[1], reverse=True)[:10])
            top_paths = dict(sorted(self.path_hits.items(), key=lambda x: x[1], reverse=True)[:10])
            suspicious_conns = [
                {
                    "key": k,
                    "count": r.count,
                    "reasons": r.reasons[:5],
                    "avg_score": round(statistics.mean(r.scores), 1) if r.scores else 0,
                    "bytes": r.total_bytes
                }
                for k, r in self.connections.items() if r.suspicious
            ]
            suspicious_conns.sort(key=lambda x: x["avg_score"], reverse=True)
            return {
                "total_events": self.total_events,
                "suspicious_count": self.suspicious_count,
                "active_connections": len(self.connections),
                "top_domains": top_domains,
                "top_user_agents": top_uas,
                "top_paths": top_paths,
                "top_suspicious_connections": suspicious_conns[:10],
                "uptime_seconds": round(time.time() - self.start_time, 1),
                "version": CONFIG["version"]
            }

tracker = ConnectionTracker()

def parse_http_request(raw_data: bytes) -> Optional[dict]:
    try:
        text = raw_data.decode("utf-8", errors="replace")
        if "\r\n\r\n" in text:
            header_part, body = text.split("\r\n\r\n", 1)
        else:
            header_part, body = text, ""
        lines = header_part.split("\r\n")
        if not lines:
            return None
        parts = lines[0].split()
        if len(parts) < 3:
            return None
        method, target, version = parts[0], parts[1], parts[2]
        headers = {}
        for line in lines[1:]:
            if ":" in line:
                k, v = line.split(":", 1)
                headers[k.strip().lower()] = v.strip()
        host = headers.get("host", "")
        path = target
        query = ""
        if "?" in target:
            path, query = target.split("?", 1)
        return {
            "method": method.upper(),
            "path": path,
            "query": query,
            "version": version,
            "headers": headers,
            "host": host,
            "user_agent": headers.get("user-agent", ""),
            "referer": headers.get("referer", ""),
            "content_length": int(headers.get("content-length", 0) or 0),
            "content_type": headers.get("content-type", ""),
            "body_preview": body[:300],
            "raw_size": len(raw_data)
        }
    except Exception as e:
        logger.debug(f"parse_http_request error: {e}")
        return None

def parse_url_components(url: str) -> dict:
    try:
        parsed = urlparse(url)
        qs = parse_qs(parsed.query)
        return {
            "scheme": parsed.scheme,
            "netloc": parsed.netloc,
            "path": parsed.path,
            "query_params": {k: v[0] if len(v) == 1 else v for k, v in qs.items()},
            "fragment": parsed.fragment
        }
    except Exception:
        return {}

def extract_identifiers_from_query(query: str) -> List[str]:
    found = []
    patterns = [
        r"(?:uid|user_id|userid|id)=([a-zA-Z0-9\-_]{8,})",
        r"(?:sid|session|sessionid)=([a-zA-Z0-9\-_]{8,})",
        r"(?:did|device|deviceid)=([a-zA-Z0-9\-_]{8,})",
        r"(?:cid|client|clientid)=([a-zA-Z0-9\-_]{8,})",
        r"(?:aid|anon|anonymous)=([a-zA-Z0-9\-_]{8,})",
    ]
    for pat in patterns:
        for m in re.finditer(pat, query, re.IGNORECASE):
            found.append(m.group(1))
    return found

def score_event(event: dict) -> int:
    dummy = ConnectionRecord("tmp")
    reasons, score = tracker._analyze(event, dummy)
    return score

def check_local_http_listeners() -> List[str]:
    ports = [80, 443, 8080, 8443, 3128, 8888, 9999, 8000, 8008, 8081, 9000, 9090, 3000, 5000, 5001, 8880]
    findings = []
    for port in ports:
        try:
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(0.2)
            if sock.connect_ex(("127.0.0.1", port)) == 0:
                findings.append(f"Local port {port} is open")
            sock.close()
        except Exception:
            pass
    return findings

def is_suspicious_domain(domain: str) -> Tuple[bool, str]:
    domain = domain.lower().strip()
    for pat in TRACKER_DOMAIN_PATTERNS:
        if re.search(pat, domain):
            return True, f"Matches tracker pattern"
    if tracker._looks_like_dga(domain):
        return True, "Possible DGA domain"
    bad = ["spy", "track", "monitor", "beacon", "exfil", "c2", "malware", "stealer", "logger"]
    for kw in bad:
        if kw in domain:
            return True, f"Keyword: {kw}"
    return False, "Clean"

def generate_domain_hash(domain: str) -> str:
    return hashlib.sha256(domain.encode("utf-8")).hexdigest()[:16]

def generate_request_fingerprint(event: dict) -> str:
    parts = [
        event.get("method", ""),
        event.get("host", ""),
        event.get("path", ""),
        event.get("user_agent", "")[:80]
    ]
    return hashlib.sha256("|".join(parts).encode()).hexdigest()[:20]

def simulate_http_traffic_monitor(duration: float = 8.0) -> dict:
    logger.info(f"Starting traffic simulation for {duration:.1f}s")
    samples = [
        {"src_ip": "192.168.1.100", "dst_ip": "142.250.185.78", "dst_port": 443, "method": "GET",
         "host": "www.google-analytics.com", "path": "/collect", "user_agent": "Mozilla/5.0 (compatible; TrackerBot/1.0)", "frequency": 15, "content_length": 0},
        {"src_ip": "10.0.0.5", "dst_ip": "185.199.108.153", "dst_port": 80, "method": "POST",
         "host": "beacon.tracker-service.net", "path": "/pixel.gif", "user_agent": "SpywareAgent/2.1", "content_length": 14500, "frequency": 70},
        {"src_ip": "192.168.1.50", "dst_ip": "93.184.216.34", "dst_port": 80, "method": "GET",
         "host": "example.com", "path": "/", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36", "frequency": 1, "content_length": 0},
        {"src_ip": "172.16.0.10", "dst_ip": "203.0.113.45", "dst_port": 8080, "method": "POST",
         "host": "exfil.data-drop.net", "path": "/upload/data", "user_agent": "DataCollector/3.0", "content_length": 52000, "frequency": 4},
        {"src_ip": "192.168.1.77", "dst_ip": "31.13.72.36", "dst_port": 443, "method": "GET",
         "host": "pixel.facebook.com", "path": "/tr", "user_agent": "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15", "frequency": 3, "content_length": 0},
        {"src_ip": "10.0.0.22", "dst_ip": "151.101.1.140", "dst_port": 443, "method": "POST",
         "host": "api.segment.io", "path": "/v1/track", "user_agent": "SegmentAnalytics/1.0", "content_length": 2200, "frequency": 22},
        {"src_ip": "192.168.0.55", "dst_ip": "13.32.0.1", "dst_port": 443, "method": "GET",
         "host": "d.adroll.com", "path": "/pixel", "user_agent": "AdRollBeacon/1.2", "frequency": 9, "content_length": 0},
        {"src_ip": "172.16.1.99", "dst_ip": "54.239.28.85", "dst_port": 443, "method": "POST",
         "host": "telemetry.internal-metrics.com", "path": "/v2/report", "user_agent": "TelemetryAgent/4.1", "content_length": 18000, "frequency": 35},
        {"src_ip": "10.1.1.8", "dst_ip": "104.16.0.1", "dst_port": 443, "method": "GET",
         "host": "cdn.mixpanel.com", "path": "/track", "user_agent": "Mixpanel-Swift/3.0", "frequency": 11, "content_length": 0},
        {"src_ip": "192.168.2.14", "dst_ip": "151.101.64.1", "dst_port": 443, "method": "POST",
         "host": "api.amplitude.com", "path": "/2/httpapi", "user_agent": "Amplitude/2.0", "content_length": 3100, "frequency": 18},
    ]
    start = time.time()
    idx = 0
    while time.time() - start < duration:
        ev = samples[idx % len(samples)].copy()
        ev["timestamp"] = datetime.now().isoformat()
        if "headers" not in ev:
            ev["headers"] = {
                "host": ev["host"],
                "user-agent": ev["user_agent"],
                "accept": "*/*" if "Spyware" in ev["user_agent"] or "Agent" in ev["user_agent"] else "text/html,application/xhtml+xml",
                "accept-language": "en-US,en;q=0.9" if "Mozilla" in ev["user_agent"] else "",
            }
            if ev.get("content_length", 0) > 0:
                ev["headers"]["content-length"] = str(ev["content_length"])
                ev["headers"]["content-type"] = "application/json"
        tracker.add_event(ev)
        idx += 1
        time.sleep(0.35)
    logger.info("Simulation finished")
    return tracker.get_report()

class ObscuraAntiHTTPEngine:
    def __init__(self):
        self.tracker = tracker
        self.running = False
        self.alerts: List[dict] = []
        logger.info(f"Obscura Anti-HTTP Engine v{CONFIG['version']} ready")

    def start_monitoring(self, duration: Optional[float] = None):
        self.running = True
        logger.info("Monitoring loop started")
        try:
            if duration:
                report = simulate_http_traffic_monitor(duration)
                self._process_report(report)
            else:
                while self.running:
                    report = simulate_http_traffic_monitor(5.0)
                    self._process_report(report)
                    time.sleep(CONFIG["scan_interval"])
        except KeyboardInterrupt:
            logger.info("Stopped by user")
        finally:
            self.running = False
            self.print_final_report()

    def _process_report(self, report: dict):
        if report["suspicious_count"] >= CONFIG["alert_threshold"]:
            alert = {
                "time": datetime.now().isoformat(),
                "level": "HIGH",
                "message": f"Suspicious events: {report['suspicious_count']} (threshold {CONFIG['alert_threshold']})",
                "top_domains": report.get("top_domains", {}),
                "top_connections": report.get("top_suspicious_connections", [])[:3]
            }
            self.alerts.append(alert)
            logger.critical(f"[CRITICAL] {alert['message']}")

    def scan_once(self) -> dict:
        logger.info("Running single scan cycle")
        if CONFIG["enable_local_port_scan"]:
            local = check_local_http_listeners()
            for item in local:
                logger.warning(f"[LOCAL] {item}")
        report = simulate_http_traffic_monitor(4.0)
        self._process_report(report)
        return report

    def print_final_report(self):
        report = self.tracker.get_report()
        print("\n" + "=" * 72)
        print("OBSCURA ANTI-HTTP SPY  -  FINAL REPORT")
        print("=" * 72)
        print(f"Total events analyzed     : {report['total_events']}")
        print(f"Suspicious events         : {report['suspicious_count']}")
        print(f"Active connections        : {report['active_connections']}")
        print(f"Uptime (seconds)          : {report['uptime_seconds']}")
        print(f"Engine version            : {report['version']}")
        print("-" * 72)
        print("Top tracker / suspicious domains:")
        for dom, cnt in report.get("top_domains", {}).items():
            print(f"  {dom}: {cnt}")
        print("-" * 72)
        print("Top suspicious connections:")
        for conn in report.get("top_suspicious_connections", [])[:5]:
            print(f"  {conn['key']}  score={conn['avg_score']}  hits={conn['count']}  bytes={conn['bytes']}")
            for r in conn["reasons"][:2]:
                print(f"      - {r}")
        print("=" * 72)
        print("Stay private.")
        print("=" * 72 + "\n")

    def export_json_report(self, filename: str = "obscura_report.json"):
        data = {
            "report": self.tracker.get_report(),
            "alerts": self.alerts,
            "config": {k: v for k, v in CONFIG.items()},
            "generated_at": datetime.now().isoformat(),
            "tool": "Obscura Anti-HTTP Spy"
        }
        with open(filename, "w", encoding="utf-8") as f:
            json.dump(data, f, indent=2, ensure_ascii=False)
        logger.info(f"JSON report written to {filename}")

def print_banner():
    print("Obscura Anti-HTTP Spy Detection System")
    print("Defensive HTTP surveillance & spyware indicator engine")
    print("Use only on networks you own or are authorized to monitor\n")

def validate_environment() -> bool:
    logger.info("Environment check")
    if sys.version_info < (3, 7):
        logger.error("Python 3.7+ required")
        return False
    logger.info(f"Python {sys.version.split()[0]} OK | Platform: {sys.platform}")
    return True

def deep_path_analysis(path: str) -> dict:
    result = {
        "length": len(path),
        "segment_count": path.count("/"),
        "has_query": "?" in path,
        "has_fragment": "#" in path,
        "suspicious_tokens": [],
        "score": 0
    }
    tokens = [
        "track", "pixel", "beacon", "collect", "log", "report", "exfil",
        "c2", "cmd", "data", "upload", "sync", "match", "fingerprint",
        "telemetry", "analytics", "metrics", "heartbeat", "agent"
    ]
    low = path.lower()
    for t in tokens:
        if t in low:
            result["suspicious_tokens"].append(t)
            result["score"] += 5
    if re.search(r"/v[0-9]+/", path):
        result["score"] += 3
    if re.search(r"\.(gif|png|js)(?:\?|$)", path, re.IGNORECASE):
        result["score"] += 4
    return result

def header_entropy(headers: dict) -> float:
    if not headers:
        return 0.0
    blob = "".join(f"{k}={v}" for k, v in headers.items())
    if not blob:
        return 0.0
    counts = Counter(blob)
    length = len(blob)
    ent = 0.0
    for c in counts.values():
        p = c / length
        if p > 0:
            ent -= p * (p.bit_length() - 1)
    return round(ent, 4)

def correlation_score(events: List[dict]) -> float:
    if not events:
        return 0.0
    hosts = [e.get("host", "") for e in events]
    return round(len(set(hosts)) / len(events), 4)

def batch_analyze(events: List[dict]) -> dict:
    local = ConnectionTracker()
    for ev in events:
        local.add_event(ev)
    return local.get_report()

def build_synthetic_dataset(n: int = 40) -> List[dict]:
    base_hosts = [
        "www.google-analytics.com", "pixel.facebook.com", "api.segment.io",
        "cdn.mixpanel.com", "d.adroll.com", "example.com", "github.com",
        "beacon.tracker-service.net", "exfil.data-drop.net", "telemetry.internal-metrics.com"
    ]
    base_paths = [
        "/collect", "/tr", "/v1/track", "/track", "/pixel", "/", "/upload/data",
        "/v2/report", "/pixel.gif", "/api/v1/collect"
    ]
    base_uas = [
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
        "SpywareAgent/2.1", "TelemetryAgent/4.1", "SegmentAnalytics/1.0",
        "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15",
        "DataCollector/3.0", "AdRollBeacon/1.2"
    ]
    methods = ["GET", "POST", "HEAD", "PUT"]
    out = []
    for i in range(n):
        out.append({
            "src_ip": f"192.168.{(i % 200) + 1}.{(i * 5) % 250}",
            "dst_ip": f"10.{(i % 50)}.{(i * 3) % 200}.{(i * 7) % 200}",
            "dst_port": 443 if i % 3 else 80,
            "method": methods[i % len(methods)],
            "host": base_hosts[i % len(base_hosts)],
            "path": base_paths[i % len(base_paths)],
            "user_agent": base_uas[i % len(base_uas)],
            "content_length": (i * 211) % 30000,
            "frequency": (i % 40) + 1,
            "referer": "" if i % 4 == 0 else "https://example.com/page",
            "headers": {
                "user-agent": base_uas[i % len(base_uas)],
                "host": base_hosts[i % len(base_hosts)],
                "accept": "*/*" if i % 5 == 0 else "text/html,application/xhtml+xml"
            }
        })
    return out

def run_self_test() -> bool:
    logger.info("Running self-test")
    events = build_synthetic_dataset(25)
    report = batch_analyze(events)
    ok = report["total_events"] == 25 and report["suspicious_count"] > 0
    logger.info(f"Self-test {'PASSED' if ok else 'FAILED'} | events={report['total_events']} suspicious={report['suspicious_count']}")
    return ok

def main():
    print_banner()
    if not validate_environment():
        sys.exit(1)
    if not run_self_test():
        logger.warning("Self-test reported issues, continuing anyway")
    engine = ObscuraAntiHTTPEngine()
    print("Options:")
    print("  1. Single scan")
    print("  2. Continuous monitoring (simulated)")
    print("  3. Export JSON report and exit")
    print("  4. Exit")
    print()
    try:
        choice = input("Select [1-4]: ").strip()
    except EOFError:
        choice = "1"
    if choice == "1":
        engine.scan_once()
        engine.print_final_report()
    elif choice == "2":
        print("Continuous mode (Ctrl+C to stop)...")
        engine.start_monitoring()
    elif choice == "3":
        engine.scan_once()
        engine.export_json_report()
        engine.print_final_report()
    else:
        print("Exit.")
        return
    print("Session finished.")

if __name__ == "__main__":
    main()


class FrequencyAnalyzer:
    def __init__(self, window: int = 120):
        self.window = window
        self.buckets: Dict[str, Deque[float]] = defaultdict(lambda: deque())
        self.lock = threading.Lock()

    def record(self, key: str, ts: Optional[float] = None):
        if ts is None:
            ts = time.time()
        with self.lock:
            q = self.buckets[key]
            q.append(ts)
            cutoff = ts - self.window
            while q and q[0] < cutoff:
                q.popleft()

    def rate(self, key: str) -> float:
        with self.lock:
            q = self.buckets.get(key)
            if not q:
                return 0.0
            now = time.time()
            cutoff = now - self.window
            while q and q[0] < cutoff:
                q.popleft()
            return len(q) / max(self.window / 60.0, 0.1)

    def top_rates(self, n: int = 10) -> List[Tuple[str, float]]:
        with self.lock:
            rates = [(k, self.rate(k)) for k in list(self.buckets.keys())]
        rates.sort(key=lambda x: x[1], reverse=True)
        return rates[:n]

class PathScorer:
    def __init__(self):
        self.compiled = [re.compile(p, re.IGNORECASE) for p in SUSPICIOUS_PATH_PATTERNS]

    def score(self, path: str) -> Tuple[int, List[str]]:
        hits = []
        total = 0
        for i, cre in enumerate(self.compiled):
            if cre.search(path):
                hits.append(SUSPICIOUS_PATH_PATTERNS[i])
                total += 12
        if re.search(r"[0-9a-f]{32}", path, re.IGNORECASE):
            hits.append("long hex token in path")
            total += 8
        if re.search(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", path, re.IGNORECASE):
            hits.append("uuid-like token in path")
            total += 6
        return min(total, 50), hits

class DomainScorer:
    def __init__(self):
        self.compiled = [re.compile(p, re.IGNORECASE) for p in TRACKER_DOMAIN_PATTERNS]

    def score(self, domain: str) -> Tuple[int, List[str]]:
        hits = []
        total = 0
        for i, cre in enumerate(self.compiled):
            if cre.search(domain):
                hits.append(TRACKER_DOMAIN_PATTERNS[i])
                total += 15
        if tracker._looks_like_dga(domain):
            hits.append("dga-like")
            total += 14
        labels = domain.split(".")
        if labels and len(labels[0]) > 25:
            hits.append("very long leftmost label")
            total += 7
        return min(total, 50), hits

class UAScorer:
    def score(self, ua: str) -> Tuple[int, List[str]]:
        hits = []
        total = 0
        low = ua.lower()
        for kw in SUSPICIOUS_UA_KEYWORDS:
            if kw in low:
                hits.append(kw)
                total += 18
                break
        if len(ua) < CONFIG["short_ua_len"]:
            hits.append("short-ua")
            total += 10
        if not any(x in low for x in ("mozilla", "chrome", "safari", "firefox", "edge", "opera")):
            if ua and "bot" not in low and "spider" not in low:
                hits.append("non-browser-ua")
                total += 9
        return min(total, 40), hits

path_scorer = PathScorer()
domain_scorer = DomainScorer()
ua_scorer = UAScorer()
freq_analyzer = FrequencyAnalyzer(180)

def full_event_score(event: dict) -> dict:
    path_s, path_h = path_scorer.score(event.get("path", ""))
    dom_s, dom_h = domain_scorer.score(event.get("host", ""))
    ua_s, ua_h = ua_scorer.score(event.get("user_agent", ""))
    method = event.get("method", "").upper()
    cl = event.get("content_length", 0)
    extra = 0
    extra_hits = []
    if method == "POST" and cl >= CONFIG["large_post_bytes"] and not event.get("referer"):
        extra += 22
        extra_hits.append("large-post-no-referer")
    if method not in ("GET", "POST", "HEAD", "OPTIONS") and method:
        extra += 10
        extra_hits.append(f"method-{method}")
    total = path_s + dom_s + ua_s + extra
    key = f"{event.get('src_ip')}:{event.get('dst_ip')}:{event.get('dst_port')}"
    freq_analyzer.record(key)
    rate = freq_analyzer.rate(key)
    if rate > 15:
        total += 20
        extra_hits.append(f"high-rate-{rate:.1f}/min")
    return {
        "total_score": min(total, 100),
        "path_score": path_s,
        "domain_score": dom_s,
        "ua_score": ua_s,
        "extra_score": extra,
        "path_hits": path_h,
        "domain_hits": dom_h,
        "ua_hits": ua_h,
        "extra_hits": extra_hits,
        "rate_per_min": round(rate, 2)
    }

def analyze_batch_with_scores(events: List[dict]) -> List[dict]:
    results = []
    for ev in events:
        sc = full_event_score(ev)
        results.append({
            "event": {
                "host": ev.get("host"),
                "path": ev.get("path"),
                "method": ev.get("method"),
                "ua": (ev.get("user_agent") or "")[:60]
            },
            "score": sc
        })
    results.sort(key=lambda x: x["score"]["total_score"], reverse=True)
    return results

def detect_beaconing_candidates(min_score: int = 40) -> List[dict]:
    candidates = []
    with tracker.lock:
        for key, rec in tracker.connections.items():
            if rec.timing.is_regular_beacon():
                avg = statistics.mean(rec.scores) if rec.scores else 0
                if avg >= min_score or rec.suspicious:
                    candidates.append({
                        "key": key,
                        "hits": rec.count,
                        "avg_score": round(avg, 1),
                        "reasons": rec.reasons[:4],
                        "regular_beacon": True
                    })
    candidates.sort(key=lambda x: x["avg_score"], reverse=True)
    return candidates

def export_detailed_csv(filename: str = "obscura_details.csv"):
    import csv
    with open(filename, "w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(["key", "count", "suspicious", "avg_score", "bytes", "reasons"])
        with tracker.lock:
            for key, rec in tracker.connections.items():
                avg = round(statistics.mean(rec.scores), 1) if rec.scores else 0
                writer.writerow([
                    key, rec.count, rec.suspicious, avg, rec.total_bytes,
                    " | ".join(rec.reasons[:5])
                ])
    logger.info(f"CSV exported to {filename}")

def summarize_threat_level(report: dict) -> str:
    sc = report.get("suspicious_count", 0)
    if sc == 0:
        return "LOW"
    if sc < CONFIG["alert_threshold"]:
        return "MEDIUM"
    if sc < CONFIG["alert_threshold"] * 3:
        return "HIGH"
    return "CRITICAL"

def print_threat_summary(report: dict):
    level = summarize_threat_level(report)
    print(f"\nThreat level: {level}")
    print(f"Suspicious events: {report.get('suspicious_count', 0)}")
    beacons = detect_beaconing_candidates()
    if beacons:
        print(f"Possible beaconing connections: {len(beacons)}")
        for b in beacons[:3]:
            print(f"  {b['key']}  score={b['avg_score']}  hits={b['hits']}")
    print()


class SessionTracker:
    def __init__(self, idle_timeout: int = 600):
        self.sessions: Dict[str, dict] = {}
        self.idle_timeout = idle_timeout
        self.lock = threading.Lock()

    def update(self, src_ip: str, host: str, path: str, method: str):
        key = f"{src_ip}|{host}"
        now = time.time()
        with self.lock:
            if key not in self.sessions:
                self.sessions[key] = {
                    "first": now,
                    "last": now,
                    "requests": 0,
                    "methods": Counter(),
                    "paths": Counter(),
                    "hosts": set()
                }
            s = self.sessions[key]
            s["last"] = now
            s["requests"] += 1
            s["methods"][method] += 1
            s["paths"][path] += 1
            s["hosts"].add(host)
            self._cleanup(now)

    def _cleanup(self, now: float):
        dead = [k for k, v in self.sessions.items() if now - v["last"] > self.idle_timeout]
        for k in dead:
            del self.sessions[k]

    def active_count(self) -> int:
        with self.lock:
            self._cleanup(time.time())
            return len(self.sessions)

    def top_talkers(self, n: int = 10) -> List[dict]:
        with self.lock:
            items = sorted(self.sessions.items(), key=lambda x: x[1]["requests"], reverse=True)[:n]
            return [
                {
                    "session": k,
                    "requests": v["requests"],
                    "duration": round(v["last"] - v["first"], 1),
                    "top_path": v["paths"].most_common(1)[0][0] if v["paths"] else "/"
                }
                for k, v in items
            ]

session_tracker = SessionTracker()

def enrich_event(event: dict) -> dict:
    enriched = dict(event)
    host = event.get("host", "")
    path = event.get("path", "")
    query = event.get("query", "")
    if query:
        ids = extract_identifiers_from_query(query)
        if ids:
            enriched["extracted_ids"] = ids
    path_info = deep_path_analysis(path)
    enriched["path_analysis"] = path_info
    score_info = full_event_score(event)
    enriched["score_detail"] = score_info
    src = event.get("src_ip", "")
    session_tracker.update(src, host, path, event.get("method", "GET"))
    return enriched

def process_raw_log_line(line: str) -> Optional[dict]:
    line = line.strip()
    if not line:
        return None
    patterns = [
        r'(?P<src>\d+\.\d+\.\d+\.\d+).*"(?P<method>[A-Z]+) (?P<path>[^"]+) HTTP/[\d.]+".*',
        r'(?P<method>[A-Z]+)\s+(?P<path>\S+)\s+HTTP/[\d.]+\s+Host:\s*(?P<host>\S+)',
    ]
    for pat in patterns:
        m = re.search(pat, line)
        if m:
            gd = m.groupdict()
            return {
                "src_ip": gd.get("src", "0.0.0.0"),
                "method": gd.get("method", "GET"),
                "path": gd.get("path", "/"),
                "host": gd.get("host", ""),
                "user_agent": "",
                "content_length": 0,
                "raw_line": line[:200]
            }
    return None

def ingest_log_file(path: str, max_lines: int = 5000) -> int:
    count = 0
    try:
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            for i, line in enumerate(f):
                if i >= max_lines:
                    break
                ev = process_raw_log_line(line)
                if ev:
                    tracker.add_event(ev)
                    count += 1
    except FileNotFoundError:
        logger.warning(f"Log file not found: {path}")
    return count

def compute_risk_vector(report: dict) -> dict:
    sc = report.get("suspicious_count", 0)
    total = max(report.get("total_events", 1), 1)
    ratio = sc / total
    domain_count = len(report.get("top_domains", {}))
    conn_count = len(report.get("top_suspicious_connections", []))
    level = summarize_threat_level(report)
    return {
        "suspicious_ratio": round(ratio, 4),
        "unique_bad_domains": domain_count,
        "suspicious_connections": conn_count,
        "threat_level": level,
        "recommendation": (
            "Investigate top domains and connections immediately" if level in ("HIGH", "CRITICAL")
            else "Continue monitoring" if level == "MEDIUM"
            else "No immediate action required"
        )
    }

def format_report_text(report: dict) -> str:
    lines = []
    lines.append("OBSCURA ANTI-HTTP REPORT")
    lines.append(f"Events: {report.get('total_events')} | Suspicious: {report.get('suspicious_count')}")
    lines.append(f"Connections: {report.get('active_connections')} | Uptime: {report.get('uptime_seconds')}s")
    risk = compute_risk_vector(report)
    lines.append(f"Threat: {risk['threat_level']} | Ratio: {risk['suspicious_ratio']}")
    lines.append(f"Advice: {risk['recommendation']}")
    lines.append("Top domains:")
    for d, c in list(report.get("top_domains", {}).items())[:8]:
        lines.append(f"  {d} -> {c}")
    return "\n".join(lines)

def save_text_report(filename: str = "obscura_report.txt"):
    report = tracker.get_report()
    text = format_report_text(report)
    with open(filename, "w", encoding="utf-8") as f:
        f.write(text)
        f.write("\n\n")
        f.write(json.dumps(report, indent=2, ensure_ascii=False))
    logger.info(f"Text report saved to {filename}")

class RateLimiter:
    def __init__(self, max_per_second: float = 50.0):
        self.max_per_second = max_per_second
        self.tokens = max_per_second
        self.updated = time.time()
        self.lock = threading.Lock()

    def allow(self) -> bool:
        with self.lock:
            now = time.time()
            elapsed = now - self.updated
            self.tokens = min(self.max_per_second, self.tokens + elapsed * self.max_per_second)
            self.updated = now
            if self.tokens >= 1.0:
                self.tokens -= 1.0
                return True
            return False

ingest_limiter = RateLimiter(100.0)

def safe_add_event(event: dict) -> bool:
    if not ingest_limiter.allow():
        return False
    tracker.add_event(event)
    return True
