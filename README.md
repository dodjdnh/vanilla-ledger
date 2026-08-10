<div align="center">
  <h1>✨ Vanilla Ledger</h1>
  <p><strong>一个零依赖、原生实现的个人记账本</strong></p>
  <p>原生 HTML / CSS / JavaScript · Node.js API · 暗色模式 · 移动端适配</p>
  <p>
    <img src="https://img.shields.io/badge/Frontend-Vanilla%20JS-F7DF1E?style=flat-square&logo=javascript&logoColor=111827" alt="Vanilla JavaScript" />
    <img src="https://img.shields.io/badge/Backend-Node.js-339933?style=flat-square&logo=nodedotjs&logoColor=white" alt="Node.js" />
    <img src="https://img.shields.io/badge/Dependencies-0-111827?style=flat-square" alt="Zero Dependencies" />
  </p>
</div>

> 不依赖 React、Vue、Tailwind 或图表库，只用浏览器原生能力和一个 Node.js API，就完成一套轻量的日常记账体验。

## 核心特性

| 能力 | 实现 |
| --- | --- |
| 记账 | 日期、分类、备注和多笔金额输入 |
| 统计 | 日 / 周 / 月视图、分类环形图和超支提醒 |
| 体验 | Glassmorphism、暗色模式、移动端底部导航和微交互 |
| 存储 | 服务端 JSON 持久化，离线时自动回退到 localStorage |
| 依赖 | 前端单文件 index.html，后端只使用 Node.js 原生 API |

## 本地预览

只查看前端时，可以直接打开 index.html。此时浏览器会使用 localStorage 作为本地临时存储。

如果要启动持久化 API：

~~~powershell
$env:PORT=3001
$env:LEDGER_DATA_DIR="$pwd\data"
node server.js
~~~

API 地址：http://127.0.0.1:3001/api/records。

前端部署时需要让静态文件服务把 /api/records 反向代理到这个 API；仓库提供的持久化部署脚本已经包含 Nginx 配置。

## 持久化部署

推荐使用带 systemd 和 Nginx 配置的脚本：

~~~powershell
.\deploy-persistent.ps1 -User ubuntu -HostIp 你的服务器IP
~~~

脚本会：

1. 上传 index.html 和 server.js。
2. 配置 ledger-api.service 运行 Node.js API。
3. 配置 Nginx 托管静态文件并代理 /api/records。
4. 将数据持久化到服务器的 /var/lib/ledger/records.json。

如果只需要上传前端静态文件，也可以使用：

~~~powershell
.\deploy.ps1 -User ubuntu -HostIp 你的服务器IP
~~~

## 目录

~~~text
.
├── index.html              # 单文件前端
├── server.js               # 原生 Node.js API
├── deploy.ps1              # 静态文件部署
└── deploy-persistent.ps1   # API + Nginx 持久化部署
~~~

## 开发注意事项

- 不要在项目中引入 PM2，避免干扰服务器上其他进程。
- index.html 中的样式、结构和交互逻辑高度集中，修改时请保留核心 id 与 data-* 属性。
- 生产环境请为服务器配置、数据目录和反向代理增加访问控制与备份策略。
