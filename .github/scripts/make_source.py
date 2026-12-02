"""產生 SideStore / AltStore 的來源檔 source.json。

GitHub Actions 會傳入環境變數：REPO、TAG、VERSION、BUILD、IPA_PATH。
"""
import json
import os
from datetime import datetime, timezone

repo = os.environ["REPO"]           # 例如 yourname/PhotoSwipe
tag = os.environ["TAG"]             # 例如 build-12
version = os.environ["VERSION"]     # 例如 1.0.12（必須和 IPA 內的版本號一致）
build = os.environ["BUILD"]         # 例如 12
ipa_path = os.environ["IPA_PATH"]

owner = repo.split("/")[0]
base = f"https://github.com/{repo}/releases/download/{tag}"

source = {
    "name": "PhotoSwipe 滑滑整理",
    "identifier": f"io.github.{owner.lower()}.photoswipe.source",
    "subtitle": "左滑刪除、右滑保留，快速整理相簿",
    "iconURL": f"{base}/icon.png",
    "website": f"https://github.com/{repo}",
    "apps": [
        {
            "name": "滑滑整理",
            "bundleIdentifier": "com.example.photoswipe",
            "developerName": owner,
            "subtitle": "左滑刪除、右滑保留",
            "localizedDescription": (
                "用左滑 / 右滑快速整理相簿。\n"
                "右滑保留、左滑放進待刪除清單，確認後才真正刪除，"
                "照片會移到「最近刪除」，30 天內可復原。"
            ),
            "iconURL": f"{base}/icon.png",
            "tintColor": "6C5CE7",
            "category": "photo-video",
            "versions": [
                {
                    "version": version,
                    "buildVersion": build,
                    "date": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
                    "localizedDescription": f"自動編譯 #{build}",
                    "downloadURL": f"{base}/PhotoSwipe.ipa",
                    "size": os.path.getsize(ipa_path),
                    "minOSVersion": "17.0",
                }
            ],
            "appPermissions": {
                "entitlements": [],
                "privacy": {
                    "NSPhotoLibraryUsageDescription": "需要讀取你的相簿，才能讓你滑動整理照片，並刪除你選擇的照片。"
                },
            },
        }
    ],
    "news": [],
}

with open("source.json", "w", encoding="utf-8") as f:
    json.dump(source, f, ensure_ascii=False, indent=2)
print(json.dumps(source, ensure_ascii=False, indent=2))
