# OpenHub → Flutter 复刻说明

> 创意与功能来源：早期参考了 [ThirtyDegreesRay/OpenHub](https://github.com/thirtydegreesray/OpenHub)
> 的产品形态，本项目的代码、界面与实现均为重写，与其不再有代码层面的依赖关系。

把 [OpenHub](https://github.com/hanximeng/OpenHub)（Java/Android 版，GPL-3.0）整体复刻为 Flutter 应用。
Java 原版留在 `E:\code\openhub-ui` 作参考实现（含调试用 mock 服务 `devtools/mock_server.py` 与 fixtures）。

## 定位与视觉

- 视觉基线：`KonaTa simpleWhite` 规范 —— 浅灰蓝画布（#F0F4F7 / 深色 #0E1014）+ 纯白卡片
  （深色 #171A20）+ 0.8dp 细边 + **零卡片阴影**；强调色（默认 #2196F3）只用于主 CTA /
  选中态 / 进度 / 链接。
- 圆角层级：卡片 16 / 字段 12 / 按钮 14 / 图标块 10 / 胶囊 999。
- 间距：页面 16、卡内 16（紧凑 14）、卡间 16、区块 24。
- 排版：AppBar 17/500；卡片标题 16/600；正文 14/400（行高 1.55）；说明 12；元信息 11/500。

## 技术栈

- Flutter 3.44 / Dart 3.12
- `flutter_riverpod`（状态）、`go_router`（路由）、`dio`（网络）、`cached_network_image`、
  `shared_preferences`（本地设置 / token）、`url_launcher`、`intl`、`html`、`flutter_markdown`
- 模型为手写 `fromJson`（不引入 freezed/build_runner，避免 codegen 循环；字段命名与 GitHub API 对齐）

## 目录

```text
lib/
  theme/        设计令牌（AppTokens）+ ThemeData（AppTheme）
  widgets/      AppCard / AppCardGroup / AppCardItem / AppIconBlock / AppButton /
                AppIconButton / AppChip / AppBadge / SectionLabel / EmptyState /
                SkeletonList / ResponsiveContent
  data/models/  GithubUser / Repository / GithubEvent / Issue
  data/api/     GithubApi（dio，支持 MOCK_BASE）
  state/        prefs / 外观（主题+强调色）/ 登录态 / api provider
  features/     news / repo / settings / login
  app/          AppShell（Drawer）+ router + app
  util/         时间与数字格式化
```

## 本地运行

**交付命名规范**：`openhub-<version>-<abi>.apk`（例：`openhub-0.0.203-arm64.apk`）。
版本号写进文件名，避免同名文件被下载端/浏览器缓存命中；同时每次交付都会升 build number
并更新关于页里的构建戳。

**版本策略**：发布前一律 `0.0.x`，不进入 `1.0.0`。

```powershell
$env:PUB_HOSTED_URL='https://pub.flutter-io.cn'
$env:FLUTTER_STORAGE_BASE_URL='https://storage.flutter-io.cn'

# 1) 起 mock 服务（无需 GitHub 账号）
python E:\code\openhub-ui\devtools\mock_server.py

# 2) 构建（Android 模拟器访问宿主机用 10.0.2.2）
flutter build apk --debug --dart-define=MOCK_BASE=http://10.0.2.2:8787

# 3) 实机/桌面调试时把 MOCK_BASE 指向 127.0.0.1:8787
```

**注意**：本机无法直连 `services.gradle.org`，`android/gradle/wrapper/gradle-wrapper.properties`
 已指向本地发行包 `file:///E:/tools/gradle-9.1.0-all.zip`（腾讯镜像下载）。

### 发布包（自签）

```powershell
flutter build apk --release --split-per-abi `
  --dart-define=GITHUB_CLIENT_ID=... --dart-define=GITHUB_CLIENT_SECRET=...
```

- 签名：`android/key.properties` + `tool/openhub-release.jks`（均 gitignore）；
  证书 `CN=OpenHub`，SHA-256 `e274959a…17a2b06`，有效期 10000 天。
- 产物：`app-arm64-v8a-release.apk`（约 20.6 MB）、`app-armeabi-v7a-release.apk`（约 18.3 MB），
  构建后复制到 `dist/openhub-release-arm64.apk` / `dist/openhub-release-arm32.apk`。
- 首次安装需允许「未知来源」；覆盖安装旧 debug 包会因签名不同失败，需先卸载。

## 进度

- [x] 工程骨架、路由（Shell + Drawer）、主题令牌与共享组件
- [x] 数据层：GitHub API 客户端（mock 开关）、用户/仓库/事件/Issue 模型
- [x] 信息流页、仓库详情页（概览）、设置页（主题/强调色）、登录页（Token）
- [x] Trending 页（抓取网页并解析 `article.Box-row`，今日/本周/本月切换）
- [x] 搜索页（仓库 / 用户切换）、用户主页（资料卡 + 仓库列表）
- [x] 仓库详情扩展：Issues / 最近提交 / 文件列表三个区块（数据来自 mock 的 contents、commits、issues）
- [x] Issue 详情页（状态、标签、正文、评论数）、通知页（原因 Chip + 仓库跳转）
- [x] 深色主题验收：`shots/09-news-dark.png`（#0E1014 画布 / #171A20 卡片 / 24% 白细边）
- [x] 文件内容查看（行号 + 等宽 + 换行/复制）、分支与 Release 区块
- [x] 关注 / 粉丝列表页、关于页（GPL-3.0 与上游仓库链接）
- [x] 截图：`10-blob.png`、`11-about.png`、`12-followers.png`
- [x] README Markdown 渲染（`flutter_markdown`，标题/列表/代码块样式对齐令牌）
- [x] 本地收藏与足迹（SharedPreferences 持久化，仓库页星标切换、访问自动记足迹）
- [x] 截图：`13-markdown.png`、`14-bookmarks.png`
- [x] 轻量语法着色（关键字/字符串/数字/注释，颜色复用 accent/success/warning/textTertiary）
- [x] Issue 评论列表（模型 + API + 卡片，含头像/时间）
- [x] 窄屏与字号回归：360dp + TextScale 1.3 无裁切（`17-narrow-360-ts13.png`）
- [x] 写操作：Issue 评论发布（底部输入面板 + 登录校验 + 失败提示，`18-issue-compose.png`）
- [x] 新建 Issue（标题 + Markdown 描述 + 提交，`19-new-issue.png`）
- [x] 抽屉头展示登录用户头像 / 昵称 / @login，点击打开 GitHub 主页；
      未登录时显示 App 图标并引导登录（`38-drawer-user-avatar.png`）
- [x] 骨架屏固定高度导致的 18px 溢出修复；新增 `MOCK_DELAY_MS` 便于截取加载态
- [x] 仓库页重构为 5 个 Tab（概览 / 文件 / 提交 / Issues / Releases），
      并打通原先"能看不能用"的入口：
      - 概览：默认分支 → 分支列表；最近提交 / Issues / Release 预览均可点，「全部」切 Tab
      - 文件：目录可逐层进入（`FilesPage`），文件进代码页
      - 提交：按分支查看（`/repo/:o/:n/commits?branch=`）
      - Issues：open / closed / all 过滤，条目进详情
      - Releases：全部列表 + 详情页（Markdown 说明、附件大小、附件下载）
      - 附件下载目前走系统浏览器（GitHub 资产需要登录态，应用内下载器未做）
- [x] `flutter analyze` 无 error；debug APK 可构建
- [x] 模拟器验收：`shots/01-news.png`、`02-trending.png`、`03-user.png`、`05-trending-fixed.png`
      （Impeller 在 swiftshader 上会崩，已在 manifest 关闭 `EnableImpeller`）
- [ ] 超出既定范围、尚未做：编辑 Issue、多语言切换、OAuth 授权登录（当前仅 PAT）、
      Collections / Topics / Wiki 三个次级页面

## 完成度与偏差

既定范围（信息流 / Trending / 搜索 / 仓库 / 文件与提交 / Issue / 用户 / 通知 / 设置 / 登录）
全部实现，并在模拟器上用 mock 数据逐屏截图验收。

有意偏差：

1. **模型**用手写 `fromJson` 而非 freezed codegen —— 避免每改一个字段都跑 build_runner；
   如需 codegen 可平滑替换（字段与 GitHub API 对齐）。
2. **登录**只保留内嵌 GitHub 登录页（OAuth 授权码模式）：
   - `WebView` 直接打开 `github.com/login/oauth/authorize`，账号密码与二次验证都在 GitHub
     页面内完成；App 拦截回调地址上的 `code`，再换成 token。
   - OAuth App `OpenHub`：Client ID `Ov23lifoWpNWO3LpnBZ3`（公开），Callback URL
     `https://github.com/hanximeng`（客户端拦截，不会真的跳过去）。
   - **client secret 不进仓库**：放在 `tool/oauth.local.env`（已 gitignore），
     用 `tool/build_apk.ps1` 构建时通过 `--dart-define` 注入；直接 `flutter build` 会得到
     “缺少 OAuth client secret” 的提示页。
   - 已知风险：client secret 打包进 APK 后可以被逆向提取。只自用没问题；如果要公开分发，
     应改成一个极小的中转服务（Cloudflare Worker 等）代换 token，客户端只拿 code。
3. **多语言**仅中文文案；原版 15 种语言未迁。
4. **代码高亮**是轻量关键字着色，不引入 highlight.js 级别依赖。

## 品牌素材

全部由 `assets/images/app_icon.png` 与 Android res 提供，源图取自同一张插画：

| 用途 | 位置 | 规格 |
|---|---|---|
| 桌面图标（自适应） | `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher*.xml` + `mipmap-*/ic_launcher_foreground.png` | 108dp 画布满铺，系统按 72dp 安全区裁切 |
| 桌面图标（传统/圆形） | `mipmap-*/ic_launcher.png`、`ic_launcher_round.png` | 48–192px 圆角方/圆 |
| 图标底色 | `res/values/ic_launcher_background.xml` | `#302842`（取自原图四角） |
| 启动画面 | `res/drawable*/launch_background.xml`、`drawable-nodpi/launch_logo.png`、`values-v31/styles.xml` | 128dp 圆形 + `#F0F4F7` 底；Android 12+ 走系统 splash |
| App 内展示 | `assets/images/app_icon.png` | 512px 圆角满铺，用于关于页与抽屉头 |

要点：**图片必须铺满画布且不透明**。带透明边的圆形抠图会被系统/平台按 contain 缩放，
透明区染成背景色后看起来就是「白圈套小圆」——OAuth badge 与 Android 图标是同一个坑。

## 协议

派生自 GPL-3.0 的 OpenHub，本工程同样以 **GPL-3.0** 发布，保留原作者版权声明
（ThirtyDegreesRay / hanximeng）。
