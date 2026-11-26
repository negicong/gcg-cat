# 港城莞小流浪・校园流浪动物站点

一个单文件的静态网站，双击 `index.html` 就能打开。图鉴结构参考了苏大「未来喵之家」，会员与投稿的形态参考了同校的 [space-d.com](https://space-d.com)，按港城莞（香港城市大学・东莞）的情况重做。

现在站点里只有 1 份示例档案（豆花），用来展示卡片和详情页的样式；另有一套完整的会员流程（注册 / 登录 / 提交新发现 / 留言 / 补照片 / 审核），**但账号和投稿只存在当前这台设备的浏览器里**。原因和解决办法写在「会员系统」一节。

## 页面结构

只有一个 `index.html`，七个栏目靠地址栏的 `#` 切换：



* 首页：主视觉、四组数字、常客预览、日常四件事、救助流程、绝育说明、会员入口

* 花名册：当前只有一只样板猫，可按状态 / 物种 / 性别 / 绝育筛选，也能搜名字和出没点

* 档案详情：照片、基本信息、性格小传、值班记录、按状态变化的行动提示、留言与照片（只有一只时不出上一份 / 下一份）

* 会员中心：注册 / 登录；登录后显示我的提交、我的留言，管理员另有审核台、档案管理和全站编辑入口，主管理员还有角色管理

* 提交新发现：会员填表提交没建档的猫，先进入待审队列

* 救助指南：先判断的三步、六种常见场景、投喂规范、TNR 说明、紧急联络

* 关于我们：缘起、时间线、分工、物资与账目、会员规则

站内只做档案、救助记录和会员投稿。档案页的留言用于补充近况，不承载其他用途。

手机上会自动变成单栏、双列卡片和折叠菜单。

## 会员系统怎么用



1. 打开 `#/account`，用昵称 + 邮箱 + 密码注册。密码用 SHA-256 加盐后存在本地，不存明文。

2. **这台设备上的第一个账号会自动成为主管理员**（`role: owner`）。这是为了让你在一台电脑上就能演示完整流程：提交 → 审核 → 收录。

3. 会员在 `#/submit` 填表，最多传 3 张照片；照片在浏览器里压到 1000px、JPEG 0.72 后再存，省空间。

4. 提交后状态是「待核实」，只出现在会员中心，不进入公开花名册。

5. 管理员在会员中心的「审核台」点通过，档案会被标成「新发现」并出现在花名册；驳回要写一句原因，会员能看到。

6. 会员在任意档案下留言，最多带 2 张照片；留言即时公开。

## 管理员能改什么

三级身份：主管理员（`owner`）、次级管理员（`admin`）、会员（`member`）。主管理员是第一个注册的账号，不能通过界面转让；次级管理员由主管理员在「角色管理」里授权或取消。旧版本（只有一个 `admin` 角色时）建的第一个管理员账号，打开新版后会自动升级成主管理员。

两种管理员都能做：



* **审核台**：通过或驳回会员提交的新发现

* **档案管理**：改任何一只猫的名字、物种、性别、年龄、绝育、状态、出没点、首次记录、标签、一句话、故事、值班记录、照片；也能新增一份档案，或把整条档案删掉（删掉的不会在花名册里出现，可以从「恢复已删除的档案」找回）

* **页面文字与图片**：点「进入全站编辑」后，首页、花名册、救助指南、关于我们、提交页和页脚的标题、段落、条目、链接文字都能直接点着改；点页面上的配图可以换图。改完点底部的「保存」，存在 `gcw_db_v1` 的 `content` / `images` 里，下次打开还在

只有主管理员能做：



* **角色管理**：把会员设成次级管理员，或把次级管理员退回会员；主管理员自己不能被改

编辑的边界：会员中心、投稿表单的输入框、花名册卡片和档案详情是按数据生成的，文字不进入全站编辑，走「档案管理」改；顶部站点名、导航、统计数字和账号页的说明文案也不在可编辑范围内。全站编辑用的是页面顺序做键，改完 HTML 结构（增删段落）后，旧改动可能对不上，需要重新改一次。

### 这一版的边界



* 账号、投稿、留言、照片、页面改动都写在 `localStorage`（键名 `gcw_db_v1`），换设备、换浏览器、清缓存都会丢

* 没有真正的多用户：别人在自己电脑上注册，看不到你这边的内容，也看不到你授权的次级管理员

* 演示数据的上限约 5MB，大概能存十几条带图投稿；存不下时会提示清理

* 页面底部和会员中心都标了「演示版本」，正式上线前请换成真实说明

## 接后端（要真正多人使用，必须做这一步）

推荐的免费路径：**Supabase + GitHub Pages**。前端仍是这份静态文件，把本地存储换成 Supabase 的 REST 接口即可。

需要改的地方都集中在脚本的「本地数据库」一节：



* `loadDB()` / `saveDB()`：改成读写 Supabase 的 `users`、`animals`、`comments` 表

* `currentUser()` / `setSession()`：改成 Supabase Auth（邮箱密码或 magic link）

* `pwHash()`：接 Auth 后可以删掉，密码由服务端管理

* 审核、投稿、留言三个写入点：改成 `insert` / `update`，并用行级权限限制「只有管理员能改 `status`」

建表 SQL 参考：



```
-- 会员资料，id 对应 auth.users.id
create table profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null,
  role text not null default 'member',   -- member | admin | owner
  joined_at timestamptz default now()
);

-- 会员提交的新发现
create table submissions (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  species text not null,          -- cat | dog
  sex text, age text, neuter text,
  place text, note text,
  contact text,
  images text[],                  -- 先存 Storage 的公开 URL
  status text not null default 'pending',  -- pending | approved | rejected
  review_note text,
  submitted_by uuid references profiles(id),
  created_at timestamptz default now()
);

-- 档案下的留言
create table comments (
  id uuid primary key default gen_random_uuid(),
  animal_id text not null,        -- 种子档案用 douhua 这种 id，投稿用 submissions.id
  body text,
  images text[],
  author uuid references profiles(id),
  created_at timestamptz default now()
);
```

照片不要存 base64 进数据库，改用 Supabase Storage 的 bucket，前端只存 URL。评论和投稿的读接口用匿名 key，写接口要求登录；`submissions.status` 的更新只允许 `role = 'admin'`。

如果不想碰 Supabase，也可以让学校给一台小服务器，跑 Node + SQLite/Postgres，前端把 `fetch` 地址指过去。工作量比 Supabase 大，但数据在自己手里。

## 换成你们的真实资料

**1. 照片**

裁成竖版 4:5（比如 900×1125），宽度 900 左右就够了，存进 `assets/`，文件名用英文或拼音，避免空格和中文。首页那张插画换成校园照片时保持 16:9。

**2. 动物档案**

在 `index.html` 里搜索 `const ANIMALS`，每条是一只：



| 字段         | 说明                              |
| ---------- | ------------------------------- |
| `id`       | 英文短名，用在链接里，如 `douhua`           |
| `name`     | 你们叫它的名字                         |
| `species`  | `cat` 或 `dog`                   |
| `sex`      | 母 / 公 / 未知                      |
| `age`      | 1-2 岁、约 5 个月、未知                 |
| `neuter`   | 已绝育 / 未绝育 / 计划绝育 / 未知           |
| `status`   | 健康 / 需要帮助 / 新发现 / 走失 / 去喵星 / 其他 |
| `place`    | 常出没的地方                          |
| `since`    | 第一次被记录的时间                       |
| `img`      | `assets/` 里的文件名                 |
| `line`     | 一句话，卡片上显示那句                     |
| `traits`   | 标签，如 `['亲人','贪吃']`              |
| `story`    | 正文段落，数组，每段一条                    |
| `logs`     | 值班记录，`{d:'2026.11.20', t:'……'}` |
| `featured` | 写 `true` 会出现在首页「常常碰见的几张脸」       |

「新发现」不用手写，是会员投稿通过审核后自动生成的。首页数字、筛选按钮都是按数据自动算的。

**3. 文案**

首页大标题、关于页的时间线、「现在缺」的物资清单、账目表（现在是示例数字），直接在 HTML 里搜原文改。

**4. 联系方式**

页脚和关于页写的是「公众号 / 小红书：港城莞小流浪」「微信群：找值班同学」这类通用说法，换成真实的账号、群二维码或邮箱。

## 发布到 GitHub Pages（和参考站点一样的做法）



1. 新建仓库，比如 `campus-strays`

2. 把 `index.html` 和整个 `assets/` 传到仓库根目录（`index.html` 必须和 `assets` 同级）

3. 仓库 Settings → Pages → Source 选 `Deploy from a branch`，分支 `main`，目录 `/ (root)`，保存

4. 一两分钟后访问 `https://<用户名>.github.io/campus-strays/`

注意：GitHub Pages 是公开静态托管，**不要**把真实会员数据、后台密钥写进前端。接 Supabase 时只用匿名 key，service\_role key 绝不能出现在页面里。

## 这一版还没做的



* 档案、账目、时间线是示例内容，只为看效果

* 会员数据只在本机，不能跨设备、跨人共享（见上一节）

* 没有邮件验证、找回密码、封号、举报入口；正式上线前建议补上

* 图片没有做审核，管理员只能整条通过或驳回

* 走失协查地图、站内消息通知这些还没做

## 细节



* 字体走在线字体（Noto Serif SC / Noto Sans SC），断网时自动回退到宋体、黑体

* 系统开了「减少动态效果」时，滚动动画会关掉

* 图片都是懒加载，首屏只加载第一屏需要的图

* 留言和投稿的文本都做了 HTML 转义，照片由 canvas 重新编码，降低被塞入脚本的风险