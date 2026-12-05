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
