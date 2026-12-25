<p align="center">
  <img src="assets/images/app_icon.png" width="128" alt="OpenHub">
</p>

<h1 align="center">OpenHub</h1>

<p align="center">一个开源的 GitHub 移动客户端，用来在手机上看代码、跟进动态、处理问题。</p>

> 早期产品形态参考了 [ThirtyDegreesRay/OpenHub](https://github.com/thirtydegreesray/OpenHub)，
> 本项目的代码与界面均为重写，与其没有代码层面的依赖关系。

## 功能

**版本库**

- 概览（README 渲染、指标、默认分支）、文件浏览与代码查看、提交列表与逐文件 diff
- 问题列表与详情、已发布版本与附件下载、分支、标签、版本库活动
- 星标 / 取消星标、关注 / 取消关注、创建版本库分支（Fork）
- 源码 ZIP 下载、单文件下载（走系统下载器，可选镜像加速）
- 版本库管理（作者）：编辑描述与主题、上传文本或二进制文件、默认分支 / 私有 / 归档、删除、标签增删
- Wiki（抓取页面后按 Markdown 渲染，失败可改用浏览器）

**用户与组织**

- 用户主页：概览、版本库（类型筛选 + 排序 + 分页）、星标、活动、跟随者 / 跟随
- 个人 README（`login/login` 仓库）
- 跟随 / 取消跟随
- 组织页：概览、版本库、成员、活动

**问题**

- 查看问题与评论（Markdown）、创建问题、开启 / 关闭
- 发表 / 编辑 / 删除评论，评论支持写与预览
- 打标签（从版本库已有标签中选择）
- 筛选：我提出的、分配给我、提到我；「我的版本库待处理」单独分区

**发现与其它**

- 动态、全球动态、趋势（今日 / 本周 / 本月）、搜索（版本库 / 用户）
- 多账号登录（GitHub 官方授权，App 不接触密码）
- 书签与足迹（本地，支持单条 / 多选删除）
- 设置：主题与强调色、起始页面、系统下载器、镜像加速与测速、缓存控制、图片加载、语言
- 检查更新、关于页

## 许可

GPL-3.0，完整文本见 [LICENSE](LICENSE) 或 <https://www.gnu.org/licenses/gpl-3.0.txt>。

## 致谢

- 产品形态的早期参考：[ThirtyDegreesRay/OpenHub](https://github.com/thirtydegreesray/OpenHub)
- 依赖的开源项目：flutter_riverpod、go_router、dio、flutter_markdown、flutter_svg、webview_flutter、html、intl 等
