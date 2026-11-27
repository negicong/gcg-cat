# 港城莞小流浪・校园流浪动物站点

香港城市大学（东莞）校园流浪动物救助小组的站点。前端是一个 `index.html`，托管在 Netlify；账号、档案、留言、审核、页面改动都存在 Supabase，换设备用同一个邮箱登录，数据还在。

- 线上地址：https://gcg-cat.netlify.app/
- 代码仓库：https://github.com/negicong/gcg-cat
- 后端项目：Supabase（东京区，项目 ref `bzegiqgokkxcrzonborq`）

## 页面结构

只有一个 `index.html`，七个栏目靠地址栏的 `#` 切换：

- 首页：主视觉（每次进首页从档案照片池随机取一张，右上角印章显示这只猫首次出现的年月）、四组数字、常客预览、日常四件事、救助流程、绝育说明、会员入口
- 花名册：档案来自 Supabase；可按状态 / 物种 / 性别 / 绝育筛选，也能搜名字和出没点
- 档案详情：照片、基本信息、最近被看见、性格小传、值班记录、按状态变化的行动提示、留言与照片；留言和留言照片发布后即时公开，会员补充到档案相册的照片则先审核；会员可以补充或纠正名字、性别、年龄、绝育状态、出没地点、首次记录、故事、标签和值班记录；相册超过 10 张时只展示前 10 张，其余收进「查看全部图片」弹层；留言超过 20 条先显示前 20 条，相册弹层超过 24 张先显示前 24 张，都可以继续加载
- 会员中心：注册 / 登录；登录后显示收件箱、我的提交、我的留言、照片申请、档案信息补充，以及「我的全部记录」总览（只显示自己的留言、照片补充、信息补充和新发现提交）；管理员另有审核台、档案管理、全站编辑、发消息和「会员记录」查看，主管理员还有角色管理与站点设置
- 提交新发现：会员填表提交没建档的猫，先进入待审队列
- 救助指南：先判断的三步、六种常见场景、投喂规范、TNR 说明、紧急联络
- 关于我们：缘起、时间线、分工、物资与账目、会员规则

手机上自动变单栏、双列卡片和折叠菜单。

## 账号与权限

三级身份：

- `owner` 主管理员：站长账号。可以审核、改全站内容、增删改档案，还能把会员提成次级管理员
- `admin` 次级管理员：能审核、编辑内容、管理档案，但改不了别人的角色
- `member` 普通会员：能提交新发现、留言、补照片，也能申请补充或纠正档案信息

站长邮箱已经写进 Supabase 的注册触发器。用这个邮箱注册，账号会自动变成 `owner`，同时写入 `settings.ownerId`；其他邮箱注册都是 `member`。要换站长邮箱，改数据库里的 `handle_new_user()` 函数，再把 `settings.ownerId` 更新成新账号的 id。

主管理员在「会员中心 → 角色管理」里改角色，写的是 `profiles.role`，不是只存在浏览器里。主管理员自己那一行不显示下拉，避免误操作。

## 数据怎么存

Supabase 里 10 张表，前端通过 REST 接口读写：

| 表 | 存什么 |
| --- | --- |
| `profiles` | 会员资料，id 对应 `auth.users.id`，含昵称、邮箱、角色、加入时间 |
| `settings` | 站点级配置：`ownerId`，以及 `aboutHidden`（主管理员控制「关于我们」是否对普通会员隐藏） |
| `animals` | 会员投稿的档案，`data` 是整份 JSON；审核通过后前台可见 |
| `comments` | 档案下的留言；会员申请补充档案相册的照片也存在这里（`type=photo_request`），会员补充或纠正档案字段的申请同样存在这里（`type=info_request`），都带 pending/approved/rejected；管理员撤下已通过照片时标记为 removed |
| `own_animals` | 管理员直接新增的档案，不进审核队列，直接进花名册 |
| `edits` | 对样板档案的字段级修改；管理员编辑和会员信息补充审核通过后都会写这里（管理员直接新增的 `own_animals` 档案则直接改原记录） |
| `deleted` | 被删掉的档案 id；`comment:` 开头的是被管理员删掉的示例留言墓碑 |
| `content` | 全站编辑改过的文字，按页面顺序做 key；`__siteMeta` 存最近一次编辑记录 |
| `images` | 全站编辑换过的图片，存 Supabase Storage 公共 URL（旧数据迁移前仍是 data URL） |
| `messages` | 收件箱消息：管理员群发、审核结果、会员自己的提交回执；每人一行，独立记录已读时间 |

行级权限（RLS）大致是：

- 档案、留言、页面内容、图片：所有人可读；登录用户可提交；管理员可改可删
- `profiles`：登录用户可读；本人可改自己的昵称；主管理员可改角色
- `settings`：所有人可读；只有主管理员可写
- 审核动作（改 `animals.data.status`）只允许 `admin` / `owner`
- 管理员审核照片 / 档案信息时，前端会 upsert `comments`；除了 UPDATE 策略，还需要 `comments_insert_admin` 的 INSERT 策略（`with check public.is_admin()`）。当前项目已经创建
- Storage：`cat-photos` bucket 公开读；登录用户只能往自己的 `uid` 目录 insert；主管理员可以 delete 归档文件。策略见 `storage.sql`

新项目建表后，记得给 `anon` 和 `authenticated` 授权，否则 REST 会返回 401 `permission denied for table ...`。当前库已经执行过：

```sql
grant usage on schema public to anon, authenticated;
grant select on public.animals, public.comments, public.own_animals,
  public.edits, public.deleted, public.content, public.images, public.settings to anon;
grant select, insert, update, delete on public.animals, public.comments,
  public.own_animals, public.edits, public.deleted, public.content,
  public.images, public.settings to authenticated;
grant select, insert, update on public.profiles to authenticated;
```

### 收件箱

收件箱的 `messages` 表、`public.is_admin()` 和对应 RLS 已在 Supabase 项目 `bzegiqgokkxcrzonborq` 通过执行同目录的 `messages.sql` 建好；该表只对登录会员和管理员开放，启动时未登录不会请求它，登录成功后才会补拉消息和会员资料。现在：

- 管理员在会员中心「发消息」里选一个人或全体，前端会为每个收件人各写一行
- 会员在会员中心「收件箱」看消息，可单独标记已读；导航右侧的账号入口会显示未读数
- 会员投稿、留言、申请补图、申请补充档案信息后，会收到自己的提交回执；管理员审核通过 / 退回投稿、补图和档案信息时，结果会自动进入会员收件箱

真正的**邮件发送**还没有接：浏览器前端不能直接连 SMTP，Supabase 也需要额外配置邮件服务或 Edge Function。目前完成的是站内收件箱和审核通知；要做邮件，需要再定一个邮件服务（SMTP / Resend 等）和部署方式。

### 记录总览

- 会员中心顶部有「我的全部记录」，把当前会员自己的留言、照片补充、信息补充和新发现提交合成一页；只读自己的，不显示其他会员的内容
- 管理员和次级管理员的会员中心多一个「会员记录」，可以选「全部会员」或某一个人查看；这是管理员视图，普通会员不会看到这个入口
- 记录里的档案名可以点回详情页；待审核 / 已通过 / 已退回 / 已发布的状态会直接标出来

### 图片存储与 CDN

图片现在走 Supabase Storage：

- bucket：`cat-photos`，公开读；文件上限 5 MB，允许 JPEG / PNG / WebP / GIF
- 路径：`<登录用户 uid>/<archive|submission|comment|photo|site>/<随机文件名>.<扩展名>`
- 新上传的留言照片、补图、投稿、档案照片、全站编辑图片，在提交前由前端压缩到 1000–1400px，再上传到 Storage；JSON 里只存公共 URL
- 每次上传同时生成一张 360px 的 `-thumb.jpg`，卡片、详情缩略图、审核台、相册网格和会员记录用缩略图；详情主图用原图
- 图片 URL 后面带内部标记 `#thumb`，例如 `.../xxx.jpg#thumb`；渲染时 `imgSrcOf()` 会去掉 `#thumb` 得到原图，`thumbSrcOf()` 会换成 `.../xxx-thumb.jpg`
- 历史 base64 图片：管理员登录后，会员中心 → 页面文字与图片里会出现「迁移历史图片到 Storage」，点一次会把 `own_animals`、`animals`、`edits`、`comments.photos`、`images` 里的 base64 图片逐张上传，并把档案里的地址替换成 URL。迁移按图片内容去重，`img` 和 `imgs[0]` 重复的封面只会传一次
- Storage 桶和策略在 `storage.sql` 里；该文件已在项目 `bzegiqgokkxcrzonborq` 执行过，重复执行也会覆盖成同一套策略

这套结构解决的是此前最占空间的问题：`own_animals` 之前约 1.08 MB（4 只猫、每只一张约 150–210 KB 的 base64 照片），迁移后同一批图片只剩几段 URL。缩略图让列表页和审核台不再下载原图，CDN 由 Supabase Storage 提供。留言和相册的“加载更多”只是前端分批渲染，不是服务端分页；当前留言总量还不大，先避免一次性生成过多 DOM。

### 图片旧方案（已不再使用）

早期为了少配一个服务，照片在浏览器里压到 1000px、JPEG 0.72 后以 base64 data URL 存进 `animals` / `comments` 的 JSON，以及 `images` 表。现在保留这段说明，只用于理解旧数据；新上传一律走 Storage。

### 邮箱确认

Supabase 的 Authentication → Sign In / Providers 里，「Confirm email」已经关掉。注册后直接返回 session，不用去邮箱点链接。要恢复验证，打开这个开关即可，前端已经处理「没有 session，先去邮箱确认」的提示。

## 本地怎么跑

`index.html` 可以直接双击打开看样式，但 `file://` 下 Supabase 的跨域请求会被拦，登录和数据读写都不正常。本地调试起一个静态服务器：

```bash
npx serve .
# 或
python -m http.server 8123
```

然后打开 `http://localhost:8123/index.html`。

前端用到的两个常量在 `index.html` 的 Supabase 区块开头：

```js
const SB_URL = 'https://bzegiqgokkxcrzonborq.supabase.co';
const SB_KEY = 'sb_publishable_...';
```

`SB_KEY` 是 publishable key，可以公开在前端；**不要**把 `service_role` key 或 Supabase 个人访问令牌写进页面、仓库或聊天记录。

## 部署

### Netlify

站点 `gcg-cat` 已经创建，`sso_login` 已关，线上公开可访问。

```bash
npx netlify deploy --prod --dir .
```

在项目目录执行即可。只会传 `index.html` 和 `assets/` 里实际引用到的文件。

### GitHub

仓库 `negicong/gcg-cat`，主分支 `main`。推送：

```bash
git add index.html README.md messages.sql assets .gitignore
git commit -m "接入 Supabase 后端"
git push origin main
```

Netlify 已经连到 `negicong/gcg-cat` 的 `main` 分支，构建命令留空，发布目录是仓库根目录。正常情况下 push 到 main 就会自动触发一次生产部署；如果后台看到构建失败，先检查 GitHub 仓库 Settings → Deploy keys 里的 Netlify 只读密钥是否还在。

## 管理员日常操作

1. 用站长邮箱在 `#/account` 注册，自动成为主管理员
2. 会员在 `#/submit` 填表、传照片，状态是「待核实」，只出现在会员中心
3. 管理员在「审核台」通过，档案标成「新发现」并进入花名册；驳回要写原因，会员能在收件箱看到结果
4. 「档案管理」可以改任何一只猫的全部字段和多张档案照片（第一张作为封面，相册不设张数上限），新增档案直接进花名册，删除只写进 `deleted`，可以恢复
5. 「进入全站编辑」后，点页面上的标题、段落、条目直接改，点图片换图；可以先「预览」再保存，保存写 `content` / `images`，并记录最近一次编辑人和时间
6. 主管理员在「角色管理」里把会员提成次级管理员，或退回会员
7. 管理员在档案的留言区可以直接删除任何一条留言（包括站点示例留言）；会员留言删云端 `comments` 行，示例留言写 `deleted` 表墓碑，删完不能恢复
8. 会员在档案相册上方申请补充照片，管理员在「照片申请」里通过后，照片会进入该档案的相册；退回可以在会员中心看到状态
9. 主管理员在「站点设置」里可以隐藏「关于我们」：隐藏后普通会员和未登录访客看不到入口、也打不开页面，管理员和次级管理员仍可查看和编辑；设置写在 `settings.aboutHidden`
10. 管理员在会员中心的「发消息」里可以给任意会员或全体会员发站内消息；会员的收件箱会显示未读数和审核结果
11. 档案详情超过 10 张图片时，只展示前 10 张，其余收进「查看全部图片」弹层；「最近被看见」取该猫最新一条会员留言的提交时间

全站编辑用页面顺序做 key（如 `chome1`）。大改 HTML 结构、增删段落后，旧改动可能对不上，需要重新改一次。

## 还没做的

- 没有找回密码、封号、举报入口
- 留言里的照片仍不单独审核；档案相册的补充照片有管理员审核
- 没有 Storage，图片以 base64 存在数据库里
- 走失协查地图没做
- 账目、时间线仍是示例内容，需要替换成真实数据
- 真实邮件通知没接：站内收件箱已经能用，但发邮件还需要邮件服务 / Edge Function

## 细节

- 字体走在线字体（Noto Serif SC / Noto Sans SC），断网回退宋体、黑体
- 系统开了「减少动态效果」时，滚动动画会关掉
- 图片懒加载，首屏只加载需要的图
- 留言和投稿文本都做 HTML 转义，照片由 canvas 重新编码，降低被塞脚本的风险
- 前端保存是整份快照 diff：新增/改动走 upsert，删掉的 key 走 delete，`saveDB()` 是异步的，所有写操作都要 `await`
