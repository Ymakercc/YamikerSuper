# 部署到正式环境

前端和 Discourse 使用同一个域名。服务器上的 Nginx 负责 HTTPS，并按地址分流：

| 地址 | 由谁处理 |
| --- | --- |
| `/`、`/community`、`/wiki`、`/toolbox`、`/about`、`/inbox`、`/members/*`、`/manage/spaces`、`/t/*` 页面 | 前端 |
| `/ys-assets/*` | 前端静态文件 |
| 搜索引擎访问的 `/t/*` | Discourse |
| 其余全部，例如接口、注册、登录、账号设置、`/admin`、上传文件 | Discourse |

必须使用同一个域名。登录状态和防伪造令牌都依赖这一点，分成两个域名后前端无法登录。

> 验证情况：分流规则和前端流程已经在 Nginx 1.26 与 Discourse 2027.1.0-latest（提交 0ea4aaa）的测试环境中跑通。
> 测试环境使用自签名证书，直接连接 Discourse 端口。下面的 `launcher` 重建、socket 连接、证书申请和真实邮件服务还没有在真实服务器上测试。

## 1. 准备

- 一个域名，已解析到服务器。服务器在中国大陆时，域名需要先完成 ICP 备案。
- 一台 Linux 服务器，至少 1 GB 内存和 10 GB 磁盘，建议 2 GB 内存和 20 GB 磁盘以上。
- 一个发信服务（SMTP）。注册验证和找回密码都要发邮件，没有它就无法注册。
- 决定注册方式：开放注册、邀请注册，或注册后由管理员审核。在 Discourse 后台“设置 → 登录”中修改。

下文用 `community.example.com` 代表你的域名。

## 2. 安装 Discourse

按[官方安装说明](https://github.com/discourse/discourse/blob/main/docs/INSTALL-cloud.md)安装 Docker 和 `/var/discourse`，然后编辑 `/var/discourse/containers/app.yml`：

```yaml
templates:
  - "templates/postgres.template.yml"
  - "templates/redis.template.yml"
  - "templates/web.template.yml"
  - "templates/web.ratelimited.template.yml"
  # HTTPS 由外面的 Nginx 处理，不要启用 web.ssl 和 web.letsencrypt.ssl。
  - "templates/web.socketed.template.yml"

# 删除或注释整个 expose 段，80 和 443 端口留给外面的 Nginx。

env:
  DISCOURSE_DEFAULT_LOCALE: zh_CN
  DISCOURSE_HOSTNAME: community.example.com
  DISCOURSE_FORCE_HTTPS: true
  DISCOURSE_DEVELOPER_EMAILS: "你的管理员邮箱"
  DISCOURSE_SMTP_ADDRESS: smtp.example.com
  DISCOURSE_SMTP_PORT: 587
  DISCOURSE_SMTP_USER_NAME: "发信账号"
  DISCOURSE_SMTP_PASSWORD: "发信密码"
  DISCOURSE_NOTIFICATION_EMAIL: noreply@community.example.com

hooks:
  after_code:
    - exec:
        cd: $home/plugins
        cmd:
          - git clone https://github.com/discourse/docker_manager.git
          - git clone --depth 1 https://github.com/Ymakercc/YamikerSuper.git /tmp/yamikersuper
          - cp -r /tmp/yamikersuper/discourse-plugin/yamiker-api .
          - rm -rf /tmp/yamikersuper
```

`app.yml` 含有发信密码，不要提交到仓库。构建并启动：

```bash
cd /var/discourse
./launcher rebuild app
```

## 3. 构建并上传前端

在本地电脑上：

```bash
cd frontend
npm ci
npm run build
```

不要设置 `VITE_DISCOURSE_URL`。把 `dist` 里的内容放到服务器的 `/var/www/yamikersuper-版本号/`，再让 `/var/www/yamikersuper` 指向它：

```bash
ln -sfn /var/www/yamikersuper-20270101 /var/www/yamikersuper
```

保留上一个版本的目录，需要回退时把链接指回去即可。

## 4. 配置 Nginx

先申请证书。命令中的两个 hook 会被记住，以后自动续期时也会短暂停止 Nginx：

```bash
certbot certonly --standalone -d community.example.com \
  --pre-hook "systemctl stop nginx" --post-hook "systemctl start nginx"
```

再安装本仓库的配置：

```bash
cp deploy/nginx-page.conf /etc/nginx/snippets/yamikersuper-page.conf
cp deploy/nginx.conf /etc/nginx/sites-available/yamikersuper.conf
# 把 community.example.com 替换成你的域名
nano /etc/nginx/sites-available/yamikersuper.conf
ln -s /etc/nginx/sites-available/yamikersuper.conf /etc/nginx/sites-enabled/
nginx -t && systemctl reload nginx
```

## 5. 初始化社区

1. 打开 `https://community.example.com/signup`，用 `DISCOURSE_DEVELOPER_EMAILS` 里的邮箱注册，这个账号会成为管理员。
2. 创建默认的 8 个空间。已经存在的分类不会被修改，可以重复运行：

   ```bash
   cd /var/discourse
   ./launcher enter app
   rake yamiker:setup
   ```

   “主理人手记”“从这里开始”“结构化知识库”“AI 工具箱”只有管理人员能发新主题，成员可以回复。
3. 在前端右上角头像菜单打开“管理空间”，调整分组和顺序。
4. 发布内容后，在帖子页点“内容设置”，把它放进首页精选、知识库或工具箱。

不要在正式环境运行 `seed_yamikersuper.rb`，它只创建演示数据。

建议检查的 Discourse 后台设置：

- `external system avatars enabled`：默认头像来自 Discourse 的外部服务。访问较慢时可以关闭，改为本站生成。
- `hide new user profiles`：默认隐藏新成员的个人主页。想让新成员的主页立即可见时可以关闭。

## 6. 上线检查

- 退出登录后，首页、讨论广场和一篇帖子能正常打开。
- 用另一个邮箱注册，能收到验证邮件并完成登录。
- 发帖、上传图片、回复，另一个账号能收到通知。
- 打开一篇帖子后刷新，阅读量增加。
- 举报一条内容，管理员能在“审核举报”中看到。
- 开启两步验证的账号能登录。

## 备份

- 在 Discourse 后台“备份”中开启自动备份，并选择包含上传文件。
- 备份默认保存在同一台服务器的 `/var/discourse/shared/standalone/backups/default`。服务器损坏时会一起丢失，请定期复制到别处，或设置对象存储。
- 另外保存一份 `/var/discourse/containers/app.yml`。
- 上线前，在另一台机器上完整恢复一次备份，确认能用。

## 升级和回退

- **只改了前端**：重复第 3 步。
- **改了插件或升级 Discourse**：先手动备份，再运行 `./launcher rebuild app`。重建期间网站会中断几分钟。重建会取用两者的最新代码。
- **前端回退**：把 `/var/www/yamikersuper` 指回上一个目录。
- **插件回退**：在 `app.yml` 的 `git clone` 后加一行 `- git -C /tmp/yamikersuper checkout 提交号`，并去掉 `--depth 1`，再重建。
- **Discourse 回退**：数据库升级后不能直接降级，需要用升级前的备份恢复。

升级 Discourse 后按第 6 步检查一遍，重点看阅读量。它使用的 `/srv/pv` 是 Discourse 自己前端的内部接口，可能在升级中变化。

增加新的前端页面时，要同步修改 `deploy/nginx.conf` 中的页面列表，否则刷新该页面会进入 Discourse。
