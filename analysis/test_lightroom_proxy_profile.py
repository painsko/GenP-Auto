#!/usr/bin/env python3
"""Regression checks for the Lightroom lcs-cops profile rewrite."""

from __future__ import annotations

import base64
import importlib.util
import json
import sys
import types
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
ADDON = (
    ROOT
    / "work"
    / "GenP-v4.2.2-UI"
    / "resources"
    / "mitmproxy"
    / "mitmproxy_genuine_fullguard.py"
)


class _FakeResponse:
    def __init__(self, body: bytes) -> None:
        self.status_code = 200
        self.content = body

    def get_text(self, strict: bool = False) -> str:
        return self.content.decode("utf-8")


class _FakeFlow:
    def __init__(self, body: bytes) -> None:
        self.response = _FakeResponse(body)


def _load_addon():
    fake_http = types.SimpleNamespace(HTTPFlow=object)
    fake_ctx = types.SimpleNamespace(options=types.SimpleNamespace())
    fake_mitmproxy = types.ModuleType("mitmproxy")
    fake_mitmproxy.http = fake_http
    fake_mitmproxy.ctx = fake_ctx
    previous = sys.modules.get("mitmproxy")
    sys.modules["mitmproxy"] = fake_mitmproxy
    try:
        spec = importlib.util.spec_from_file_location("_test_lightroom_proxy_addon", ADDON)
        assert spec is not None and spec.loader is not None
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        return module
    finally:
        if previous is None:
            sys.modules.pop("mitmproxy", None)
        else:
            sys.modules["mitmproxy"] = previous


def _cops_document(payload: dict) -> dict:
    encoded = base64.b64encode(json.dumps(payload).encode("utf-8")).decode("ascii")
    return {"asnp": {"payload": encoded}, "workflow": {"id": "starttrial"}}


def main() -> int:
    failures: list[str] = []
    try:
        addon = _load_addon()
        original = {
            "profileStatus": "PROFILE_UNAVAILABLE",
            "profileStatusReason": 3000,
            "profileStatusReasonText": "Profile Unavailable due to no purchase",
            "responseType": "PROVISIONAL",
            "appLicenseMode": "RESIDUAL",
            "relationshipProfile": "[]",
            "legacyProfile": "{}",
            "unrelatedField": "keep-me",
        }
        flow = _FakeFlow(json.dumps(_cops_document(original)).encode("utf-8"))
        rewritten = addon._lightroom_licensed_profile(flow)
        document = json.loads(rewritten)
        payload = json.loads(base64.b64decode(document["asnp"]["payload"]))

        assert "workflow" not in document, "starttrial workflow must be removed"
        assert payload["profileStatus"] == "PROFILE_AVAILABLE"
        assert payload["profileStatusReason"] == 0
        assert payload["profileStatusReasonText"] == ""
        assert payload["responseType"] == "INITIAL"
        assert payload["appLicenseMode"] == "RESIDUAL", "do not invent a server licence mode"
        assert payload["unrelatedField"] == "keep-me"

        relationship = payload["relationshipProfile"]
        assert isinstance(relationship, str)
        relationship = json.loads(relationship)
        assert len(relationship) == 1
        subscription = relationship[0]

        legacy = json.loads(payload["legacyProfile"])
        assert legacy["licenseType"] == 3, "isFreeAccount is true unless licenseType is 3"
        assert legacy["licenseId"] == subscription["licenseId"]
        assert legacy["effectiveEndTimestamp"] == subscription["licenseExpiryTimestamp"]
        assert legacy["graceTime"] == 0
        assert legacy["licensedFeatures"] == []
        assert subscription["appEntitlementStatus"] == "SUBSCRIPTION"
        assert subscription["activationType"] == "NAMED_USER"
        assert subscription["billingStatus"] == "NORMAL"
        assert subscription["usedForLegacyProfile"] is True
        assert subscription["licenseExpiryTimestamp"] > subscription["profileGenerationTimestamp"]
        assert legacy["effectiveEndTimestamp"] > subscription["profileGenerationTimestamp"]

        bad = _FakeFlow(b"")
        assert addon._lightroom_licensed_profile(bad) == addon.LICENSED_PROFILE_JSON
        print("PASS: Lightroom profile rewrite keeps the subscription licence type and timestamps")
    except Exception as exc:
        failures.append(f"{type(exc).__name__}: {exc}")
        import traceback
        traceback.print_exc()

    print(f"FAILURES: {len(failures)}")
    print("RESULT: " + ("PASS" if not failures else "FAIL"))
    return 0 if not failures else 1


if __name__ == "__main__":
    raise SystemExit(main())
