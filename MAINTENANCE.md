# 中文增强版维护

根目录六个插件是当前安装快照。构建使用 upstream 中的五份原始发行文件、patches 中的差异、locales 词典和独立 ForeverCastCN。只把 dist 内安装包中的六个目录复制到游戏中。不要把整个开发仓库放进 AddOns。

## 本机命令

进入仓库后执行。当前 Mac 已配置 .venv。新电脑需先用 Python 3.9 或兼容版本运行 python3 -m venv .venv 和 .venv/bin/python -m pip install -r requirements.txt，另需 Git 和 curl。

```sh
.venv/bin/python scripts/build.py
.venv/bin/python scripts/sync.py --check
.venv/bin/python scripts/sync.py
.venv/bin/python scripts/test_pipeline.py
```

- build 校验 upstream.lock.json 的 SHA-256，应用补丁，注入翻译，检查 Lua 5.1 和 TOC，运行模拟测试，产出 dist/baseline.zip 及 baseline.json。
- sync 从 Dyres-Addons 的 GitHub Releases 读取稳定版。--check 仅查版本。也可用 scripts/sync.py --local /path/to/AddOns 指向单独解压的 CurseForge 原版目录。只采用更高版本，缺失或同版本沿用基线。不要提供已经汉化的目录。
- 升级快照保存在 .cache 下。成功后产出 dist/candidate.zip、candidate.lock.json 和 candidate.json。候选仅做静态检查，不自动运行下载的代码，也不写游戏目录。失败时旧包仍在，务必检查退出状态和报告中的版本。
- test_pipeline 在临时目录模拟一次升级及一次补丁冲突，预期出现 patch does not apply，最后显示 OK。

## 更新翻译与补丁

1. 在 locales/Common.json 修改共用翻译，插件同名 JSON 优先。保留格式占位符。DBR 用英文|职业，其余模块用上下文|英文。个性化通报仍保留在 WTF 的 Locales.lua 补丁中。
2. 报告 review 只覆盖已识别的查表和界面调用。检查新增源码中的拼接文案、自定义控件和通报。需要时为 scripts/catalog.py 增加明确的参数规则。避免翻译内部键、事件、法术判断或宏。catalog.py 单独运行仅供首次提取。
3. 补丁冲突时在原始快照副本上迁移功能，保持目录名，使用 git diff --no-index -- upstream/插件名 插件名 生成对应 patches/插件名.patch，返回值 1 表示有差异。生成补丁时使用注入词典之前的源码。核对新增文件和 TOC。若作者已采纳同一改动，去掉重复补丁。
4. 审核候选后，分别更新 upstream 原始目录和 upstream.lock.json（对应 candidate.lock.json），重建基线并比对候选包。更新根目录安装快照后再进游戏测试。升级、发布、推送及定时运行均需单独操作。

上游发行包使用各自的 LICENSE。CurseForge 自动更新仍可能覆盖本地增强，建议对定制模块关闭自动覆盖。
