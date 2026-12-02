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
date = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
ipa_url = f"{base}/PhotoSwipe.ipa"
size = os.path.getsize(ipa_path)
notes = f"自動編譯 #{build}"

# 同時提供新版（versions 陣列）與舊版（app 層級欄位）格式，
# 讓新舊版本的 SideStore / AltStore 都能解析。
# 刻意不放 appPermissions：舊版 SideStore 的格式不同，放了反而會解析失敗。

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
            # 舊版格式
            "version": version,
            "versionDate": date,
            "versionDescription": notes,
            "downloadURL": ipa_url,
            "size": size,
            # 新版格式
            "versions": [
                {
                    "version": version,
                    "buildVersion": build,
                    "date": date,
                    "localizedDescription": notes,
                    "downloadURL": ipa_url,
                    "size": size,
                    "minOSVersion": "17.0",
                }
            ],
        }
    ],
    "news": [],
}

with open("source.json", "w", encoding="utf-8") as f:
    json.dump(source, f, ensure_ascii=False, indent=2)
print(json.dumps(source, ensure_ascii=False, indent=2))
