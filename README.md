<div align="center">
  <h1>✨ Vanilla Ledger</h1>
  <p><strong>A Beautifully Minimalist, Zero-Dependency Expense Tracker</strong></p>
  <p>极致极简 · 原生美学 · 零依赖个人记账本</p>
</div>

这是一个拒绝臃肿的现代化 Web App。没有任何第三方前端框架（No React/Vue/Tailwind），仅用单文件 `index.html` 配合强大的 CSS3 特性与原生 JavaScript，便实现了媲美原生 App 的沉浸式交互体验。

## ✨ 核心特性

- **极致极简**：前端仅由一个单文件 `index.html` 构成，原生 HTML/CSS/JS，**无任何第三方框架或库（无 React/Vue/Tailwind/ECharts 等）**。
- **现代化 UI**：采用 Neumorphism 与 Glassmorphism 混合的毛玻璃风格，全面支持**动态暗黑模式 (Dark Mode)**，自带平滑的微交互动画。
- **动态图表**：纯利用 CSS3 `conic-gradient` 实现的环形饼图 (Donut Chart)，不依赖任何外部图表库。
- **多端适配**：完美的移动端底部 Tab 导航体验。
- **轻量后端**：后端采用 Node.js 原生 API 编写 (`server.js`)，无 Express、无 `npm install`。
- **双端存储**：数据优先保存在服务器 JSON 文件中，如果服务器离线，前端会自动使用 `localStorage` 作为临时兜底。

## 🚀 部署指南

本项目采用极其简单的部署方式，适用于任何 Linux 服务器。内置了基于 PowerShell 的自动化部署脚本。

### 部署依赖 (服务器)
- 操作系统：Ubuntu/Debian (推荐)
- Node.js
- Nginx

### 一键部署

在本地项目根目录运行以下 PowerShell 脚本（请根据需要修改脚本内的 IP 和 User）：

```powershell
.\deploy-persistent.ps1 -User ubuntu -HostIp 你的服务器IP
```

该脚本会自动：
1. 上传 `index.html` 和 `server.js` 到服务器。
2. 配置并启动 `systemd` 守护进程 (`ledger-api.service`) 运行 Node.js 后端。
3. 自动配置 Nginx 反向代理 `/api/records` 并代理静态文件。
4. 后端数据将持久化保存在服务器的 `/var/lib/ledger/records.json` 路径中。

## 💡 开发注意事项

- 绝对不要在此项目中使用 PM2，以防干扰服务器上可能运行的其他 PM2 进程。
- 所有 UI 的样式和功能逻辑高度耦合在 `index.html` 中，修改样式时务必保留核心的 `id` 和 `data-*` 属性。
