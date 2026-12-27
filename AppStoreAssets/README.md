# SCPHub App Store 素材

制作日期：2026-10-24 至 2026-10-26。统一采用黑白、银灰与少量青色的科技档案风；保留薄纸文件，移除厚书本。中文为简体中文。

## 文件夹

- `CreativeAssets/`：六张 Header / Search Results，以及 `Screenshots/` 下的三端三语功能截图。
- `SubscriptionProductLogos/`：原有周、月、年订阅图标，原样迁入，三个文件的 SHA-256 均与迁移前一致。

## 上传图片

| 语言 | Product page header | Search results |
| --- | --- | --- |
| 简体中文 | `CreativeAssets/Header-zh-Hans-3840x1646.png` | `CreativeAssets/SearchResults-zh-Hans-1920x1280.png` |
| 日本語 | `CreativeAssets/Header-ja-3840x1646.png` | `CreativeAssets/SearchResults-ja-1920x1280.png` |
| English | `CreativeAssets/Header-en-3840x1646.png` | `CreativeAssets/SearchResults-en-1920x1280.png` |

六张成品均为 RGB、8 bit/channel、声明 sRGB 色彩空间的无透明 PNG。Header 使用 Apple 指定的 3840 × 1646；Search Results 使用允许范围内的 1920 × 1280（3:2）。

`CreativeAssets/Review/overview.png` 为六图总览；`safe-area-overview.png` 叠加官方模板安全区，用于检查，不用于上传。

## Screenshots

`CreativeAssets/Screenshots/{iPhone,iPad,Mac}/{zh-Hans,ja,en}/` 按设备与语言分组。每组四张，顺序为浏览站点与系列、搜索档案、图文阅读、查看评论，共 36 张。

| 设备 | 上传尺寸 | 取景环境 |
| --- | --- | --- |
| iPhone | 1206 × 2622，竖屏 | iPhone 18 Pro 专用模拟器 |
| iPad | 2752 × 2064，横屏 | iPad Pro 13-inch 专用模拟器，阅读页采用竖向取景 |
| Mac | 2880 × 1800，横屏 | 原生 macOS 应用 |

界面来自实际运行的 SCPHub，未用生成式图像绘制界面。营销文字和边框采用黑白与青色，应用自身的彩色标签保持原样。阅读和评论采用真实界面的细节取景；取景范围保存在 `CreativeAssets/Sources/Captures/capture-framing.json`。离线阅读需先下载站点资料包；查看评论需要网络与 Wikidot 登录。

成品均为无透明通道的 RGB PNG。原生界面素材和可复用排版工具在 `CreativeAssets/Sources/`，总览图在 `CreativeAssets/Review/Screenshots-*-overview.png`。账号仅用于载入评论；成品不包含账号资料或登录界面。

截图中的 SCP 档案、站点标识与公开评论保留原作者及各站点的许可。本次整理不改变原有授权。图文阅读示例为 [英文 SCP-131](https://scp-wiki.wikidot.com/scp-131)、[中文 SCP-131](https://scp-wiki-cn.wikidot.com/scp-131) 与 [日文 SCP-131](https://scp-jp.wikidot.com/scp-131)，展示真实插图、图注、加粗字段和正文段落排版。搜索与大部分评论场景使用 SCP-999；Mac 日文评论使用 SCP-131。SCP-131 插图署名 VolgunStrife，遵循各原页面的 CC BY-SA 3.0 许可。

## 文案

| 语言 | Header | Search results | 功能行 |
| --- | --- | --- | --- |
| 简体中文 | 翻开档案，读见未知。 | SCP 档案阅读器 | 浏览 · 搜索 · 离线阅读 |
| 日本語 | 未知を、読み解く。 | SCPを読むアプリ | 閲覧・検索・オフライン読書 |
| English | Read the unknown. | Your SCP reader. | Browse · Search · Read offline |

功能依据：当前应用本地化资源确认支持离线浏览、搜索和阅读；离线内容需要先下载相应站点资料包。

## 设计与校验

- Header 聚焦品牌及阅读氛围；Search Results 直接说明 SCP 阅读器用途。
- Header / Search Results 的核心品牌和文案置于 Apple 官方 PSD 模板的中央安全区；外围收纳结构、档案照片和薄纸文件为可裁切装饰。
- 画面采用适合全年龄的阅读静物，无惊悚、暴力或成人元素；未加入价格、优惠、网址、商店徽章或未经验证的荣誉。
- 六图使用同一套视觉与对应语言文案；通过本地成图目视检查、文字识别及尺寸/色彩/透明通道校验。
- `CreativeAssets/validation.json` 记录六张成品的尺寸、大小、SHA-256、原始生成尺寸，以及原订阅图标的完整性证据。
- `CreativeAssets/screenshots-validation.json` 记录 36 张截图的尺寸、色彩、SHA-256、采集来源及构建/运行验证；`Review/screenshots-ocr-check.json` 记录账号、测试广告与指定不当词语检查。
- `CreativeAssets/Review/text-and-safe-area-check.json` 记录本机 OCR 的中央文案与边界结果。OCR 可能对标点和空格产生差异，文字准确性同时经过目视检查。

生成方式：内置 image_gen。`CreativeAssets/Sources/` 保留选中的原始生成图以及完整提示词。生成原图尺寸见 `validation.json` 的 `native_generation_size`；通过常规尺寸与色彩导出得到上述上传规格，未将放大导出描述为原生高分辨率生成。

尚未上传 App Store Connect。正式提交前，应在 Apple 的 Preview 工具中检查各设备和方向的实际展示；最终展示和审核以 Apple 为准。

## 官方依据（2026-10-25 核对）

- [App Store Asset Best Practices](https://developer.apple.com/app-store/asset-best-practices/)
- [Screenshot Specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)
- [Creative Assets Specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/creative-assets-specifications)
- [Header 官方 PSD 模板](https://devimages-cdn.apple.com/design/resources/download/app-store/creative_assets-product_page_header_template-static.psd)
- [Search Results 官方 PSD 模板](https://devimages-cdn.apple.com/design/resources/download/app-store/creative_assets-search_results_template-static.psd)

模板绿色区域测得的边界（左上原点，右/下为排他边界）：Header 3840 × 1646 为 `(1097, 493)–(2743, 1154)`；Search Results 3840 × 2560 为 `(836, 765)–(3004, 1795)`，1920 × 1280 导出按 1/2 比例检查。

订阅产品标识原有许可说明保持不变；文件整理本身不额外授予许可。

## 采集时发现并修复的问题

Mac 评论弹窗的旧导航容器会触发系统布局异常并退出。`scphub/scphub/src/Views/File/FileDiscussion.swift` 改用 `NavigationStack`；此改动保留在工作区供检查，尚未提交或发布。构建与实际打开、载入正文并关闭评论窗口的验证记录随素材校验文件保存。
