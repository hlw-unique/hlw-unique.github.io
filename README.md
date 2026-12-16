# luna-snow

基于 Hugo + [PaperMod](https://github.com/adityatelange/hugo-PaperMod) 的个人站点。

## 本地预览

```bash
# 首次克隆后拉取主题
git submodule update --init --recursive

# 启动本地服务
hugo server -D
```

打开 <http://localhost:1313/>。

## 内容

- 文章：`content/posts/`
- 搜索页：`content/search.md`
- 归档页：`content/archives.md`
- 关于页：`content/about.md`

## 用 Quiet 写作

文章在 [Quiet](https://quiet.md) 里写，Hugo 负责元数据和发布。`content/` 已经是 Quiet 打开的文件夹，直接在里面编辑即可。

```bash
./scripts/post.sh new "文章标题" my-post-slug   # 建带 front matter 的草稿，并在 Quiet 里打开
./scripts/post.sh preview                       # hugo server -D，Quiet 保存即刷新浏览器
./scripts/post.sh list                          # 列出还没发布的草稿
./scripts/post.sh publish my-post-slug          # draft:false + 构建检查 + 提交 + 推送
```

`publish` 默认构建通过后直接 `git push`；加 `--no-push` 只提交，加 `--keep-date` 保留原 `date`。

规则：

- 新建文章只用 `./scripts/post.sh new`。**不要**在 Quiet 里直接新建 md，那样没有 front matter，会被 Hugo 当成正式页发布。
- 草稿用 `draft: true`，GitHub Actions 构建不带 `-D`，草稿不会上线。
- 图片：Quiet 粘贴的图片保存在 `content/.assets/`，文中的 `../.assets/xxx.png` 由 `hugo.toml` 的静态挂载和 `layouts/_markup/render-image.html` 发布为 `/post-assets/xxx.png`；`publish` 会连同 `content/.assets` 一起提交。
- 站内链接用普通 Markdown（`[文字](/posts/xxx/)`），不要写 `[[双链]]`，Hugo 不认。
- 在 Quiet 里选中文段留批注，AI 代理可以读 `quiet comments` 改稿、回复并解决。

## 公式

站内使用服务端 KaTeX（Hugo `transform.ToMath`），支持：

- 行内：`$...$` 或 `\(...\)`
- 块级：`$$...$$` 或 `\[...\]`

KaTeX 的 CSS 和字体在 `static/katex/`，不依赖外部 CDN。

## 评论

Waline 配置在 `hugo.toml` 的 `[params.waline]`，当前服务端：

```text
https://blog-discuss-amber.vercel.app/
```

如果 Waline 服务端启用了 `secureDomains`，需要加入：

- `hlw-unique.github.io`
- `localhost`

## 部署

仓库：<https://github.com/hlw-unique/hlw-unique.github.io>

源码分支：`hugo`。推送到 `hugo` 分支后，GitHub Actions 会自动构建并发布到 GitHub Pages。

```bash
git push -u origin hugo
```

首次部署前，在仓库 **Settings → Pages → Source** 选择 **GitHub Actions**。

## 主题

PaperMod 以 git submodule 形式放在 `themes/PaperMod`。更新主题：

```bash
git submodule update --remote themes/PaperMod
```
