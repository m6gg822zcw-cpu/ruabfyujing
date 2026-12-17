# 梦境的素材与来源

梦境使用原创星月图标、启动画面、聊天状态动画和云昭月狐。星月图标见 `app/assets/brand/`，云昭的精灵图、动画定义与状态映射见 `app/assets/pets/yunzhao/`。生成源码为 `app/tool/make_mengjing_brand.py` 和 `app/tool/make_yunzhao.cjs`。图标生成需要 Python、CairoSVG 和 Pillow，云昭生成需要 Node 和 sharp。项目原创素材与生成脚本按 AGPL-3.0 提供。

[DSH Go 原素材使用条件](https://github.com/ccch1mneyyy/dsh-Go/blob/98ae869089dac4a2fd48b95e13cdd210083f384e/ASSETS.md) 单独约定了品牌和吉祥物等资源的使用。本衍生客户端没有重新发布这些资源或上游官网。旧目录名 whale 和 star 仅为程序接口保留，其中的文件已替换。伙伴小屋不含内置 Live2D 模型。第三方依赖、字体和库仍适用各自许可，详见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## 端上语音模型


语音通话的判停模型放在 `app/android/app/src/main/assets/speech/`，随 APK 打包，按各自的许可证使用，不受上面的品牌素材限制。
要重新下载并校验，运行 `python3 app/tool/fetch_speech_models.py`。

| 文件 / 版本 | 固定来源 | SHA256 | 许可 |
|---|---|---|---|
| `silero_vad.onnx` / Silero VAD v6.2 | [snakers4/silero-vad, be95df9](https://raw.githubusercontent.com/snakers4/silero-vad/be95df9152c0d7618fa1edfeb296fc3dae32376f/src/silero_vad/data/silero_vad.onnx) | `1a153a22f4509e292a94e67d6f9b85e8deb25b4988682b7e174c65279d8788e3` | MIT；同目录 `silero-LICENSE.txt` |
| `smart-turn-v3.2-cpu.onnx` / smart-turn v3.2 int8 | [pipecat-ai/smart-turn-v3, f766f81](https://huggingface.co/pipecat-ai/smart-turn-v3/resolve/f766f81d3cfdf7737ac64aad813d91bbfd56bf93/smart-turn-v3.2-cpu.onnx) | `2bb026316b14a660486a75b1733cd3fbab8c2fd0314dc9af7be49f8cca967e4f` | BSD-2-Clause；同目录 `smart-turn-LICENSE.txt` |

前端按 [smart-turn 的官方推理示例](https://github.com/pipecat-ai/smart-turn/blob/main/inference.py)
使用 Whisper 8 秒特征，含补齐后的波形标准化 `do_normalize=True`。
Android / JVM 的 ONNX Runtime 均固定 1.27.0（MIT）。
