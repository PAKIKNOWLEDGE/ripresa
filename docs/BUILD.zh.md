# 构建可玩目录

[English](BUILD.md) | **中文**

## 摘要

构建不再依赖任何本机绝对路径。`tools/runtime.json` 以「文件大小 + sha256」钉住
运行时，并声明它来自两个公开压缩包：本仓库的 `runtime-love12` 发布资产（LÖVE 12，
zlib/SDL3 授权）与上游 `gucci-mania` 的 `build.zip`（BASS、FFmpeg 等专有原生库）。
`tools/fetch-runtime.py` 负责下载、解包、逐文件校验，缓存位置由
`%RIPERSA_CACHE%` 决定（默认 `%LOCALAPPDATA%\Ripresa\runtime`）。
`tools\build-play.bat` 先解析并校验运行时，再组装可玩目录；任何文件哈希不符都会
直接中止，不会产出半成品。换运行时只需更新清单里的 `version`/`sources` 并发布新
资产，所有机器按哈希自动跟进。
