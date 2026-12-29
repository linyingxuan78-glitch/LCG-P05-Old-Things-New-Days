## 2026-12-29 — Rebuilt candidate and distribution preflight
- Windows run [50573154372, attempt 2](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/50573154372), pinned 2fa9e7aa919586df5b8e0b0a1ff955f99a79b682, SUCCESS. 24/24 native suites, export and source-free launch PASS. Downloaded [internal ZIP artifact 18110363489](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/50573154372/artifacts/18110363489); 39,351,838 bytes, SHA-256 fbe4667353afaf29d3c48c3b4bac964d9e10eea92c1555ef6c292738b85ba2b8, exact match to GitHub digest. Local ZIP CRC all clean, one EXE with MZ header, 109,363,632 bytes, SHA-256 feb512b11a6468f47b430268eb11e09db4743ca594e2b762837429832bce8b78, exact match to Windows smoke log. Artifact expires 2027-01-05 03:18 UTC; retain private local copy. Do not publish this INTERNAL TEST ONLY file.
- Documentation commit 3e75151 native run [52439307466](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52439307466) SUCCESS. No game runtime change.
- 162 ledger/media entries, zero errors, two warnings: owner-directed branding icon and logo still need mark review. Four hernandack CC0 music source hashes match 2026-11-23 evidence and current ledger. This is scoped provenance evidence, not all-asset legal approval. Engine notices in exported PCK not independently extracted/reviewed here.
- Platform preflight: official https://itch.io/docs/creators/pricing confirms No payments disables all payments. https://itch.io/docs/legal/terms requires eligible adult publisher or legal parental/guardian consent and competence. https://little-cozy-games.itch.io/ exists; this does not prove present account access. Official name/logo search remains open (https://www.myipo.gov.my/serchi-trad/ and https://www.wipo.int/en/web/global-brand-database/index). No official registry clearance claimed. Review AI-use disclosures accurately.
- Human gameplay/audio/device/accessibility checks and publisher approval are still NOT TESTED / NOT VERIFIED. No storefront upload; PUBLIC HOLD.

> **2026-12-29 — OWNER DECISION / 当前有效：FREE RELEASE FINALIZATION.** Feature development is frozen; the game is planned for free Windows distribution, no donations/payment requirement, ads, subscriptions, microtransactions or mandatory accounts. The 2026-12-20 tested commit is the baseline; public release remains HOLD until release gates pass. See [current authoritative release plan](FREE_RELEASE_FINALIZATION_2026-12-29.md). Earlier paid-release directions, roadmap expansion obligations, and historical pending-CI statuses below are superseded where inconsistent; preserve them as historical evidence.

## 2026-12-29 — FREE RELEASE / CURRENT
Owner approves ending feature expansion and free distribution. Baseline 2fa9e7a, Linux/Windows native 24 suites, W3 and MAT workflows SUCCESS (links in [finalization plan](FREE_RELEASE_FINALIZATION_2026-12-29.md)). Windows internal EXE built and isolated smoke PASS; historical artifact download returned 404 today. Public release remains HOLD. Human play, rights/name, exact final package and marketplace eligibility are open. Older entries below are historical and do not reopen feature-development scope.

# LCG-P05《Old Things, New Days》发行前验收总表（当前有效）
## 2026-12-09 UI 专项精修第二轮：实机复验及经营桌视觉层级（当前）
- 稳定基线 `660f379e9c4104949569c3ec0aa0e8a3a330fe64`：Native 48231417154、Windows 48231417066 均 SUCCESS。Windows artifact 16250132559；ZIP 38,760,869 bytes，本地 CRC 无错误，SHA-256 `5ae0836466f0b109e7c467322de50c976da16ca29a448927f9da7b43938716b6` 与 artifact digest 及 Drive 读回一致。原文件 ID `1DU1toHcscDcYNDzj4szfH8afHkTuE1I8` 已于 2026-12-09 12:57 MYT 原位更新，名称及目录不变。
- `ff4ec61`：W3 48231501496 与 Native 48231501381 均 SUCCESS；artifact 16248514764 CRC 无错误，SHA-256 `bb14ff2b0df02cb043c65dd84407ddccaa07908305706c23941465b3ba10b996`。实际检查19张 PNG；相册普通及大字标题正确，复验画面未见正文悬停遮挡，隔离 QA 样本滚动日志 overflow=1651.0 position=1651 reached_bottom=true，底部末尾文字和导航可见。该长文本只用于测试。
- `d8fa891` 增加经营桌常驻价格图例 CARD PRICES: COST > ASKING PRICE，将 BUY/STOCK 主要动作的 normal/hover/pressed 设为深绿色角色样式，保留原有16色商品主题、焦点与禁用状态；高对比度仍可恢复原角色样式。修正 ALL 9/FOCUS 说明和柜台处 HUD 求助条件。未调整按钮尺寸、经济规则或存档格式。
- `56d746e` 补充价格图例可读性、相邻标题布局、主要与次要按钮样式差异、高对比度恢复专项断言。Native 48232175187、Windows 48232175271 最后查询均 in_progress；经营桌新版暂未同步 Drive，须待双平台验收与后续实机视觉检查。
- 仍需核对新按钮角色的实际对比度及可读性、输入操作效率、设备性能、声音及真人试玩。未新增付费服务或素材，RELEASE HOLD / INTERNAL TEST ONLY。

## 2026-12-09 UI 专项精修第一轮：相册遮挡、页面语境和操作提示（当前）
- 采用公开专业指导（NN/g Tooltip Guidelines 与 Usability Heuristics、Xbox XAG 112–114）作为设计依据，非专家直接审查或认证。
- `0542c70` 移除相册导航按钮与阅读区覆盖正文的悬停提示；保留当前故事的 F2/Y 主动朗读并增加滚动操作说明；账本、相册和通知页面标题随状态改变；顾客求助提示与柜台实际交互条件保持一致，手柄 START 标注改为 PAUSE。未改变交易、存档或商品范围。
- `660f379` 新增页面标题、相册悬停提示、翻页及通知返回回归断言；`ff4ec61` 增加隔离 QA 长文本溢出样本，要求滚动距离为正且到达底部才通过捕捉，目标19张实际渲染图。模拟长文本不属于游戏剧情或玩家存档。
- 当前 CI：LCG P05 native Godot QA 48231417154: in_progress/pending; LCG P05 Windows 4.4.1 verification and gated internal EXE 48231417066: in_progress/pending; W3 Windows visual capture 720p and 1080p (internal) 48231501496: in_progress/pending; LCG P05 native Godot QA 48231501381: in_progress/pending。新源码及验收产物未同步 Drive；继续保留此前双平台通过的 `6b7564b`，SHA-256 `27cf4489ac200cba20cc9a08944c0017d8abff82de1ebc30cb31e3af53fd47eb`。
- 新相册修复需要实际截图复验；手柄提示须进一步实机核对；UI 系统级审查、实际听测、设备性能及真人试玩仍未完成。未新增付费服务或外部素材。RELEASE HOLD / INTERNAL TEST ONLY。

## 2026-12-09 11:33 MYT 店铺装饰验收、原包同步与视觉审查（当前）
- 稳定基线 `6b7564bd4dda0b512c233df52de100e977d1d2eb`：Native 48221216210、Windows 48221216162 均 SUCCESS；Windows artifact 16245434322，38,760,409 bytes，ZIP CRC 通过，SHA-256 `27cf4489ac200cba20cc9a08944c0017d8abff82de1ebc30cb31e3af53fd47eb` 与本地计算及 Drive 读回一致。原文件 ID `1DU1toHcscDcYNDzj4szfH8afHkTuE1I8` 原位覆盖，名称及目录不变。
- `819334d` 扩展开发专用 W3 渲染脚本，保留原13张并增加店铺前后视角、普通字体相册、大字体相册及滚动底部共5张。相册六位顾客数据仅为隔离 QA 样本，非玩家历史。CI：W3 Windows visual capture 720p and 1080p (internal) 48221648550: completed/success; LCG P05 native Godot QA 48221648430: completed/success。
- W3 48221648550 SUCCESS，artifact 16245494539；本地 CRC、SHA-256 `919124bd06ebded188ebe8341a8712a7f5591193e0099d077d5cc557c341f9ac` 一致，核查共18张 PNG，五张新图均1280×720。已实际查看新增画面：木窗框与灯具可见；后墙挂画在远景较小且右侧受教学面板遮挡；普通及大字相册正文未覆盖导航，但大字体截图中的悬停提示覆盖正文；顶部与底部画面没有明显滚动差异，此次样本不能作为实际滚动视觉验证。下一步应针对悬停遮挡与有实际溢出的滚动样本复验，不得将捕捉成功误作全部视觉通过。
- 本轮未新增经营功能，未新增付费素材或服务。实际设备性能、声音试听、真人试玩及视觉问题仍需验收。RELEASE HOLD / INTERNAL TEST ONLY。

## 2026-12-09 11:27 MYT 环境声音验收、原包同步与店铺装饰（当前）
- 稳定基线 `7f8ada4f6f7f4b3e1bab19258adcaa9684f1b30d`：Native 48220235651、Windows 48220235684 均 SUCCESS，环境声音播放资格、音量控制及经营数据保护通过自动化测试，非实际音质验收。
- Windows artifact 16245316630，38,759,400 bytes，SHA-256 `89797bcdb4c2887c11c3aaf36b664f90b3fa2736263dc6ef2c62215c8215c9e7`；Drive 原文件 ID `1DU1toHcscDcYNDzj4szfH8afHkTuE1I8` 原位更新，读回大小及 SHA-256 一致，名称及目录未变。
- UX 第十轮：`b8593c1` 在现有窗户位置添加两组木质窗框，并在后墙两侧添加两幅独立于升级装饰的店铺主题挂画；原创几何与文字，不增加外部素材、碰撞体、光源或可售商品，不改存档格式。`6b7564b` 增加数量、位置、无碰撞、无新灯光、重复创建保护、升级刷新独立性及存档无副作用专项断言。当前 CI：LCG P05 Windows 4.4.1 verification and gated internal EXE 48221216162: in_progress/pending; LCG P05 native Godot QA 48221216210: in_progress/pending；新版本未经双平台验收前不覆盖 Drive。
- 尚未实际验证新增装饰的渲染观感及硬件性能，实际音频与真人体验也未验收。未新增付费素材或服务，RELEASE HOLD / INTERNAL TEST ONLY。

## UX 第八至九轮：环境声音状态及专项验收（2026-12-09）
- 已验收并同步的稳定基线 `08b95aab4547d636ce5d06f36f50a02120482e05`：Native 48218374729、Windows 48218374732 均 SUCCESS；三处灯具及柔光设置回归通过。Windows artifact 16242844786，ZIP 38,758,462 bytes，SHA-256 `12fa7e43abba68aaf19f2e52e44be3f10598f581844d7ce8dc13e8196e8a1245`；2026-12-09 11:18 MYT 原位更新 Drive 文件 ID `1DU1toHcscDcYNDzj4szfH8afHkTuE1I8`，读回大小、SHA-256 一致，名称及目录不变。
- `9c27dd7` 将环境声播放资格与营业、窗口焦点、经营桌、暂停及其他阻止世界模拟的面板、控制练习、Master/SFX 静音统一关联。恢复时优先解除暂停而非重新开始音轨；主菜单仍停止环境声，背景音乐仍独立管理。缺少可选录音时不启动替代解码器。该提交 Native 48219971049 SUCCESS；W3 48219971052 SUCCESS（尚未检查该次截图，不代表声音验收）；Windows 48219970974 上次查询仍执行中。
- `7f8ada4` 补充真实资格函数断言：营业、失焦、经营桌、暂停与恢复、练习、日结、主菜单、Master/SFX/Music 独立音量，室内外音量系数，静默 QA 防止启动解码器，以及资金、库存、价格、销量和营业日不被声音状态改变。当前专项测试提交 CI：LCG P05 Windows 4.4.1 verification and gated internal EXE 48220235684: in_progress/pending; LCG P05 native Godot QA 48220235651: in_progress/pending。尚未覆盖 Drive。
- 此测试验证播放资格与音量参数，并不验证真实硬件的播放、暂停和恢复音质；仍需实机听测、实际性能及真人试玩。未新增付费服务、音源或玩法。RELEASE HOLD / INTERNAL TEST ONLY。

## 2026-12-09 11:06 MYT 成交动作验收、原包同步与环境精修（当前）
- 技术基线 `94bc049dc62855e7c171269bcafa2afaa748f927`：Native QA 48217359043、Windows QA 48217359197 均 SUCCESS；付款后包裹交接、暂停冻结、低动态模式及无重复结算专项回归通过。
- Windows artifact 16242823904：ZIP 38,758,121 bytes，CRC 检查通过，内含 EXE 108,685,664 bytes；本地 SHA-256 `4dee31daa3bb2b6e17202f451d1f6ddeb5c69272d17411c6a7f710dcd51ddfb2` 与 artifact digest 一致。Google Drive 原文件 ID `1DU1toHcscDcYNDzj4szfH8afHkTuE1I8` 已原位覆盖，读回大小及 SHA-256 一致，名称和目录不变。
- UX 第七轮：`3be10a9` 为原有三处室内光源增加静态灯具几何，新增六个简单盒状视觉对象，不增加光源、阴影、碰撞体或外部素材；柔光模式同步降低室内灯光能量至原值的78%，正常模式恢复原值，雨天不改变室内灯具亮度。`08b95aa` 新增灯具数量、碰撞、灯光能量恢复、重复应用及天气独立性回归。当前 CI：LCG P05 Windows 4.4.1 verification and gated internal EXE 48218374732: in_progress/pending; LCG P05 native Godot QA 48218374729: in_progress/pending。若 Windows 工作流尚未出现，不得认定已运行；新提交未覆盖 Drive。
- 此次仅为环境及舒适性精修的第一步；尚未完成灯具、包裹动画、声音的实际画面/音频验收、实体设备性能及真人试玩。未新增付费素材或服务，不更改经济玩法。RELEASE HOLD / INTERNAL TEST ONLY。

## 2026-12-09 11:00 MYT 相册验收、原包同步与成交动作精修（当前）
- 技术基线 `010a98983d04542c90e2650fe86371fcc49293b4`：Native 48216964083、Windows 48216964142 均 SUCCESS；相册滚动阅读、完整顾客记忆、字体字号组合及固定导航通过自动化回归。
- Windows artifact 16243911269：ZIP 38,756,036 bytes，CRC 检查通过，内含 EXE 108,683,872 bytes；本地 SHA-256 `9f63b2b6b44ba2b390c8ddd0f39a43aef1bd5c944978ffa8db8cc1a52c838090` 与 artifact digest 一致。Google Drive 原文件 ID `1DU1toHcscDcYNDzj4szfH8afHkTuE1I8` 已原位覆盖，读取元数据确认相同大小及 SHA-256，保留名称及目录。
- UX 第六轮：`e926a73` 在成功付款后让象征性包装从柜台抬起、移至顾客携带位置，0.42 秒内完成，复用既有付款反应时段，不额外延迟或改变经济规则。动画使用同一模拟时钟，低动态模式直接附着，失败付款不生成包裹。`94bc049` 新增柜台起点、抬起、菜单冻结、最终附着、无重复付款及低动态断言。CI：LCG P05 Windows 4.4.1 verification and gated internal EXE 48217359197: in_progress/pending; LCG P05 native Godot QA 48217359043: in_progress/pending。未将新动画提交覆盖 Drive。
- 实际相册及包裹动画画面、实际音频、玩家体验和实体设备性能尚未验收；上述设计不是专家认证。未新增付费服务或玩法。RELEASE HOLD / INTERNAL TEST ONLY。

## UX 第五轮：实机画面初审与相册滚动阅读（2026-12-09）
- `8138e13`：Windows 48215743332、Native 48215743327 均 FAILURE；日志 16242098692 显示仍有三处相册字号组合布局断言失败。原游戏包继续保留已验收的 `e2d8784`。
- W3 Windows visual capture 48215743931 SUCCESS，artifact 16242068688；已下载并核查 ZIP 中 13 张实际 Godot PNG，涵盖店铺、菜单、经营桌、帮助、设置、分类及日结等；不含旧物相册。截图初审显示暖色风格一致，但环境陈列、文字可读性仍需精修；静态截图不能证明动作或音频品质。运行日志显示 ANGLE / Microsoft Basic Render Driver，不能据此判断玩家电脑帧率。
- `9389e52` 把旧物相册正文改为独立裁切的滚动区，保留原字号、故事及顾客记忆；支持焦点、键盘/手柄滚动及朗读。 `010a989` 更新布局验收：两种字体与字号下确认阅读视窗不盖住导航、正文完整且滚动可到达末尾，不以删除内容规避错误。
- 当前验收：Native 48216964083、Windows 48216964142 最近查询均 in_progress；新提交未同步 Drive。未新增玩法与付费支出；尚未实施成交动画精修。RELEASE HOLD / INTERNAL TEST ONLY。

## 旧物相册 UX 回归与布局修复（2026-12-09，优先于历史状态）
- `d9f60da` 的 Native 48214994157、Windows 48214994184 均 FAILURE。Native 日志 artifact 16243375459：启动与导入无错误，23 组中 22 组通过；qa_customer_flow 唯一失败，四种字体/字号组合均报告 Album caption overlaps navigation at accessible font size。不得使用失败构建覆盖 Drive。
- `8138e13` 修复相册布局：图片宽度 270→208，阅读区域宽度 393→482、高度 345→398，位置调整至 (256,92)，保留原字号 23 及原大字设置；每次更新文字后重设阅读区域。保留完整故事、顾客姓名、原有无副作用及布局验收断言，不降低测试标准。
- 当前 CI：LCG P05 native Godot QA 48215743327: in_progress/pending; W3 Windows visual capture 720p and 1080p (internal) 48215743931: in_progress/pending; LCG P05 Windows 4.4.1 verification and gated internal EXE 48215743332: in_progress/pending。未完成验收前保留 Drive 已验证的 `e2d8784` 包；本轮优先修复真实布局缺陷，未修改交易动画或扩大玩法。W3 实机截图工作流如完成需检查实际产物，不可仅凭启动认定视觉验收通过。RELEASE HOLD / INTERNAL TEST ONLY。

## 2026-12-09 10:38 MYT 顾客互动验收与旧物情感体验精修（当前）
- 技术基线 `e2d8784b08d65ce960535cfe4910a6392ef98af4`：Native QA 48214184916、Windows QA 48214184892 均 SUCCESS。顾客预算、恢复步骤及输入提示通过专项回归。
- Windows artifact 16240969841，38,754,857 bytes，本地 ZIP CRC 检查通过，内含 108,682,800 bytes EXE；Google Drive 原文件 ID `1DU1toHcscDcYNDzj4szfH8afHkTuE1I8` 已原位覆盖，读回 SHA-256 `6ad8df094d86a516659f2b7839ea5c32451b8105d61f14f796661a2588f3ed3d` 与本地计算及 artifact digest 一致，未新建文件。
- UX 精修第三轮：`649d950` 旧物相册根据每位顾客最近完成的购买及帮助记录展示 Latest find for / You helped，不宣称拥有完整交易历史，不泄露未解锁故事，不改存档格式或经营规则。`d9f60da` 新增真实买家、旧记录更新、未解锁内容保护、无副作用阅读以及六位顾客在两种字体和字号下的布局回归。当前 CI：LCG P05 native Godot QA 48214994157: in_progress/pending; LCG P05 Windows 4.4.1 verification and gated internal EXE 48214994184: in_progress/pending。新提交尚未同步 Drive。
- 仍需实机视觉、声音、性能及真实玩家体验测试；以上属于公开 UX 指导衍生的设计假设，不是专家认证。RELEASE HOLD / INTERNAL TEST ONLY，未新增付费支出或玩法规模。

## 2026-12-09 10:33 MYT 商品卡片 UX 验收与顾客求助精修（当前）
- 技术基线 `ce44e7357dc4cf30d0a48260425dfc4e1f0a3ddb`：Native QA 48213230261、Windows QA 48213230270 均 SUCCESS。商品状态、受限原因、采购和挂牌价格说明与既有 27 商品布局回归通过。
- Windows artifact 16240104541，38,754,215 bytes；Google Drive 原文件 ID `1DU1toHcscDcYNDzj4szfH8afHkTuE1I8` 已原位覆盖，读回 SHA-256 `e427740ebd631942d5370f50d4846fa87463e9ddf29a1f63fb8c581fcf528adb` 与 artifact digest 一致，未新建文件。
- UX 精修第二轮：`f1616c9` 增加顾客预算、具体补货/摆货/调价提示、原请求商品图及报价提示，并使求助按键随键鼠/手柄切换。保留自主选择、显式放行与实际结账逻辑。`e2d8784` 新增预算、恢复步骤、非变更性刷新及按键切换断言。当前 CI：LCG P05 Windows 4.4.1 verification and gated internal EXE 48214184892: in_progress/pending; LCG P05 native Godot QA 48214184916: in_progress/pending。未将该新提交同步至 Drive。
- 上述 UX 为开发方设计假设，不是专家认证或真人研究结果。仍需实机视觉、音频、性能与玩家测试；RELEASE HOLD / INTERNAL TEST ONLY，未新增付费支出或经营玩法。

## 2026-12-09 10:25 MYT 存档恢复验收、原包同步与 UX 精修（当前）
- 技术基线 `9f23959fae9480b62839ed61e3f78c2d40099fb1`：Native QA 48210835917、Windows QA 48210835956 均 SUCCESS。修正测试样本后，核心存档损坏检测及备份恢复通过。
- Windows artifact 16239824946，38,753,169 bytes；Google Drive 原文件 ID `1DU1toHcscDcYNDzj4szfH8afHkTuE1I8` 原位替换成功。元数据读回确认 SHA-256 `2342b494426a7bf0c78512db882a6b7e7e9d6757694071694b9d3760497817b9` 与 artifact digest 一致，原名称及目录不变。
- UX 精修第一轮：`6ecff56` 让 BUY 操作、可用状态与原因解释共用判定；商品卡片显示资金缺口、货架已满、缺货、锁定及当前摆货动作；明确采购成本和挂牌价格，保留现有紧凑布局和经济规则。`ce44e73` 新增相关回归断言，并保留原 27 商品、多字体、大字体及布局测试。Native 48213230261、Windows 48213230270 最近查询均 in_progress；尚未同步此版本。
- UX 改善为开发方依据公开专业指导所作的设计假设，并非专家认证或真实玩家研究结果。仍需实机画面、声音、真实玩家体验及性能测试，RELEASE HOLD / INTERNAL TEST ONLY；未新增付费支出或玩法范围。

## 存档加固回归问题与修正（2026-12-09，优先于历史状态）
- `706f0b4` 的 Native 48205268021 与 Windows 48205268137 均 FAILURE；Native 22/23 组通过，qa_customer_flow 失败。日志 artifact 16239115639 确认 Godot 拒绝把 Dictionary 赋给 Array[int]，导致损坏库存测试样本实际未损坏，并触发后续三条断言失败。
- `9f23959` 仅修正测试样本：通过真实 JSON 序列化/解析构建非类型化数组，再写入损坏库存，并增加样本确实损坏的断言；没有删除或放宽原备份恢复、拒绝载入及实时进度保护断言。源码加固 `57f0e85` 保持不变。
- 修正版本 CI：LCG P05 native Godot QA 48210835917: in_progress/pending; LCG P05 Windows 4.4.1 verification and gated internal EXE 48210835956: in_progress/pending。若未完成双平台验收，不覆盖 Drive；Drive 仍为已通过16日连续经营测试的 `e4bb339` 内部包。
- 本轮优先修复回归测试，尚未实施实际帧率与内存基准测量。RELEASE HOLD / INTERNAL TEST ONLY；未扩大玩法或新增付费支出。

## 2026-12-09 09:28 MYT 连续经营稳定性验收与原包同步（当前）
- 技术基线 `e4bb33966bcfafd368a676674d510ffb698345b9`：[Native QA 48085823027](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/48085823027) SUCCESS；[Windows QA 48085823228](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/48085823228) SUCCESS。16模拟营业日、32笔交易、16次隔离存档读写及4次重新加载、14日账本窗口和顾客节点释放回归通过。非真实16天运行。
- Windows artifact 16179063606：ZIP 38,752,895 bytes。Google Drive 原文件 ID `1DU1toHcscDcYNDzj4szfH8afHkTuE1I8` 已原位覆盖，读取元数据确认大小及 SHA-256 `a0a8045b7d12fb078e1afb919d9a143e6ad0405d9770b92397d76001f840bcce` 与 GitHub artifact digest 一致，文件名及父目录保留。
- 后续存档恢复加固：`57f0e85` 对核心库存、价格及部分经营数值进行有限数值/类型校验，在读取候选文件及修改实时进度前拒绝不合格结构；保留旧九项商品数组与原范围修正逻辑。`706f0b4` 增加可解析但损坏的 pending、primary、备份回退及拒绝载入不改变实时进度的测试。Native QA 48205268021、Windows QA 48205268137 查询时均执行中，尚未验收或同步 Drive。并非所有字段的完整损坏检测。
- RELEASE HOLD / INTERNAL TEST ONLY。未改存档版本、未扩大玩法或新增付费支出。真实设备画面、声音、实体手柄、长期图形性能及权利/发行资格仍需验收。

## 2026-12-08 22:47 MYT 顾客移动优化验收与原包同步（当前）
- 技术基线 `f0f1de7b26e40aa0ba476fe998829ff681ddc720`：[Native QA 48083591786](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/48083591786) SUCCESS；[Windows QA 48083591884](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/48083591884) SUCCESS。顾客转向、短距离终点、零时间更新等回归通过。
- Windows artifact 16178996321：ZIP 38,753,304 bytes，CRC 检查通过，内含 EXE 108,681,536 bytes；本地 SHA-256 `49ba37cc5de0e733f69128759939d64bb54548a4406917d7c5604fe23547d6fb` 与 GitHub digest 一致。Google Drive 原文件 ID `1DU1toHcscDcYNDzj4szfH8afHkTuE1I8` 原位覆盖成功，读取元数据确认大小和 SHA-256 相同。
- 后续稳定性优化：`a71db03` 立即将离店顾客从场景树分离，再延迟销毁；`e4bb339` 新增16营业日、32笔交易、16次隔离存档读写、每4日加载、14日账本窗口、重复日结防护及节点释放断言。Native QA 48085823027、Windows QA 48085823228 仍执行中，尚无通过结论，未将新提交同步至 Drive。该测试是加速逻辑回归，不是16个真实营业日或长时图形、音频性能测量。
- RELEASE HOLD / INTERNAL TEST ONLY。未扩大玩法、未增加付费支出；实际画面、声音、实体手柄、长时实机、权利及发行资格验收仍待完成。

## 2026-12-08 22:36 MYT 商品视觉优化验收与原包同步（当前）
- 技术基线 `e77e3ae3d59673dbb06c4f420f788b727aa9d094`：[Native QA 48082251529](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/48082251529) SUCCESS；[Windows QA 48082251646](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/48082251646) SUCCESS。货架模型增量更新、混合 SKU 保留、手持模型清理通过回归。
- Windows artifact 16178175432：ZIP 38,752,680 bytes，CRC 检查通过，仅含 EXE 108,681,024 bytes；本地 SHA-256 `9eefae1f05751ee322d8fab5819f80a8bd3b09fe7c4bf929cf9c0f1abebeb265` 与 GitHub digest 一致。Google Drive 原文件 ID `1DU1toHcscDcYNDzj4szfH8afHkTuE1I8` 原位替换成功，重新读取元数据确认大小及 SHA-256 一致，保留文件名与父目录。
- 后续顾客移动优化：`47504f3` 限制每帧路径移动距离，急转弯先调整朝向，步态相位跟随真实移动；`f0f1de7` 测试零时间更新、短距离终点、急转弯及最终到达，并保留原交易断言。当前 CI：LCG P05 Windows 4.4.1 verification and gated internal EXE 48083591884: in_progress/pending; LCG P05 native Godot QA 48083591786: in_progress/pending。此新提交尚未同步至 Drive；视觉效果及实际设备表现未测量。
- RELEASE HOLD / INTERNAL TEST ONLY。未扩大玩法或新增付费支出；真人实机长时间运行、声音、视觉、手柄、发行资格与权利验收仍待完成。

## 2026-12-08 22:29 MYT 交互优化验收与原包同步（当前）
- 技术基线 `d5fbf32593f4f5fada86ed3370481871bd934681`：[Native QA 48079812800](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/48079812800) SUCCESS；[Windows QA 48079812961](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/48079812961) SUCCESS。键盘/手柄世界提示同步、水平位移脚步判定通过自动化。
- Windows artifact 16176857473：ZIP 38,752,088 bytes，CRC 检查通过，仅含 EXE 108,680,608 bytes；本地计算 SHA-256 `24ad8a93234dfc40fcc5161358499a8e36048da43f44416d41c05729e2c268b7` 与 GitHub artifact digest 相同。Google Drive 原文件 ID `1DU1toHcscDcYNDzj4szfH8afHkTuE1I8` 已原位覆盖；重新读取元数据，大小与 SHA-256 一致，原文件名和父目录保留。
- 后续商品视觉优化：`09a89fa` 按 SKU 复用未变化的货架模型，立即从场景移除多余商品及旧手持模型；`e77e3ae` 增加同帧连续增减库存、混合 SKU 保留、手持模型替换回归。当前验收：LCG P05 native Godot QA 48082251529: in_progress/pending; LCG P05 Windows 4.4.1 verification and gated internal EXE 48082251646: in_progress/pending。未将此新提交替换到 Drive，尚无实际 FPS 或视觉效果测量。
- RELEASE HOLD / INTERNAL TEST ONLY。仍需最新画面、实际声音、实体手柄、真人长时间运行及权利/发行资格验收；未新增付费支出或扩大玩法。

## 2026-12-08 22:16 MYT 性能优化验收与原包同步（当前）
- 技术基线 `732ca2f4cc52cfcb1ff7290323104d0d38db2b9e`：[Native QA 48057517924](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/48057517924) SUCCESS；[Windows QA 48057517858](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/48057517858) SUCCESS。重复布局、资源查找及可见性切换优化通过回归测试；未测定真实设备 FPS 增幅。
- 已下载 Windows artifact 16166691850，ZIP 38,751,914 bytes，CRC 完整性检查通过，内含 EXE 108,680,336 bytes。ZIP SHA-256 `7d7d99bc9db2eb5a55b1223a1bae6755ed7fbf2755a6c0b6a0e414ea508293f1`。Google Drive 原文件 ID `1DU1toHcscDcYNDzj4szfH8afHkTuE1I8` 已原位覆盖，元数据读取确认大小与 SHA-256 相同，文件名及父目录不变。以下较旧的包记录仅作历史证据。
- 后续体验优化：`29f1483` 将店内货架、情境图示、HUD 按键与当前键鼠/手柄输入同步，脚步声使用实际水平位移判定；`d5fbf32` 加入设备切换及零位移、垂直位移、碰撞微小抖动等测试。Windows QA 48079812961 仍执行中；本次查询尚未发现同提交的 Native 工作流。不得将其列为通过或声称已经同步至 Drive。
- RELEASE HOLD。实际声音、实体手柄、720p/1080p 最新画面及真人长时间经营仍未验收；未扩大玩法、未新增付费支出。

## 2026-12-08 新手教学完整技术基线（优先于以下历史证据）
- **游戏与测试基线：** `658e725275a0ea157a16c1b95b134b78f9eeee03`。[Native Godot QA 48043671961](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/48043671961) SUCCESS；[Windows 4.4.1 验证及内部 EXE 48043671847](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/48043671847) SUCCESS。此前 `04c4a8f` 的双平台 QA 亦成功。新手教学包括可选控制练习、Show Me 十帧五步示范、商品移动与重播、Reduced Motion、Let Me Try、字体/高对比度、卡关提示及可执行焦点定位。
- **已取得内部包：** Windows workflow artifact 16160750001，`LCG-P05_INTERNAL_TEST_ONLY.zip`，38,751,050 bytes；ZIP CRC 检查通过，仅含 `LCG-P05_INTERNAL_TEST_ONLY.exe`（108,679,632 bytes）。ZIP SHA-256：`6fc3d44bd1b44112da939a74317889abf237b17e0972726f8418401fb1ca3ebd`。该哈希针对 ZIP，不是 EXE。已下载供私下测试，未公开发行。
- **Drive 同步完成（2026-12-08）：** 原文件 `LCG_P05_LATEST_WINDOWS_INTERNAL_TEST_ONLY.zip`（ID `1DU1toHcscDcYNDzj4szfH8afHkTuE1I8`）已原位替换；重新读取 Drive 元数据确认 38,751,050 bytes，SHA-256 `6fc3d44bd1b44112da939a74317889abf237b17e0972726f8418401fb1ca3ebd` 与本地 ZIP 一致。原 ID、父文件夹及文件名不变，未新建副本。此包仍对应 `658e725` 的已验收技术基线，仅供内部试玩，不是零售发布。
- **后续性能优化待验收：** `af3caec` 减少情境指引重复隐藏/显示、重复纹理查找和未变化的教学布局重算；`732ca2f` 增加 120 次不变状态刷新与字体变化失效检查。Native run 48057517924、Windows run 48057517858 本次检查仍在执行；不得宣称 FPS 提升或已打包同步此新提交。
- **新手教学视觉/真人检查：NOT TESTED（最新提交）。** 实际运行 720p/1080p，检查普通/大字体/高对比度下全部十帧示范、三个动画结果及重播、低动态即时结果、Practice 两步及退出按钮、经营桌焦点和缺货/寄售恢复；另检查真实系统英语声音、键鼠及物理手柄、暂停后重播、正常首单、保存退出重启。不得以自动化成功替代这些人工验收。
- **RELEASE HOLD / INTERNAL TEST ONLY。** 不提高版本号，不增加经营范围或新增付费支出。当前仅冻结教学功能转入验证，保留原有发行、名称/Logo 及素材权利审查关口。
 
## 2026-12-08 当前发行证据（优先于下方历史记录）
- **当前技术基线：** `4de6c1533b9cca0b1120112241f60228c2eb045b`。 [Native Godot QA run 48018662186](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/48018662186) 已成功；[Windows run 48018662415](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/48018662415) 本次复核时仍在执行，不能视为已通过。该提交尚无本次确认的视觉验收记录。
- 之前 `2a76734` 的原生与 Windows QA 均失败（22/23 清洁通过）。原生日志 `qa_customer_flow.log` 有两条 `!has_animation(p_name)` 引擎错误，但顾客业务断言通过。测试中删除仍被混合器引用的动画是已识别的触发条件；`4de6c15` 将缺失 idle 的场景改为独立动画播放器，未放宽错误检测。
- `dee5208` 的原生、Windows 和视觉工作流均已成功；`a2c0e6b` 的结账金额和无障碍提示回归原生及 Windows 工作流成功。这些旧提交证据不能自动覆盖最新提交。
- **素材静态审查：** 从 [原生 QA run 48017775764](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/48017775764) 下载的日志归档（artifact 16148386348）中，`CURRENT_RIGHTS_AUDIT.json` 报告 media_files=155、ledger_rows=155、errors=[]、credits_synced=true。该静态子检查通过，独立于当次整体 QA 失败。当前仓库 `licenses/USED_ASSET_PROVENANCE.csv` 也实际含 155 条素材记录（146 REFERENCED_BY_GAME、7 BUNDLED_ONLY_NOT_REFERENCED、2 RUNTIME_OPTIONAL）。旧版 115/142 项数字仅为历史记录。
- 155 条来源追踪：69 原 ZIP 成员 SHA256 匹配、26 已验证父素材衍生、14 项目制作/来源复核、10 固定 CC0 镜像（未与原 ZIP 字节比对）、7 已验证 FBX 内嵌 PNG、4 原站音乐 SHA256 匹配、21 项目生成、2 官方 Git blob 字体来源、2 用户确认 AI 辅助品牌（商标未清查）。该记录并非法律权属证明。仅剩的两条静态警告对应 `assets/branding/lcg_icon.png` 与 `assets/branding/lcg_logo.png`；最终名称/Logo、素材再分发条件及实际出包内容仍需终审。
- **发行状态 HOLD。** 不新增版本号，不扩大玩法范围。待最新 Windows 构建及画面证据核实后，才覆盖原 Google Drive 内测包；实际 Windows 试玩、声音、存档、可访问性体验及权利/发行资格仍须单独签收。未对外发布，未新增付费支出。
  
## 2026-12-03 最后实机试玩前复核：当前技术证据（优先于下文历史日期）
- **Windows 目标平台：23/23 原生 Godot 4.4.1 QA PASS，严格导入、主场景、Export Templates 打包及源码之外的独立 EXE 启动全部通过。** [Windows run 47069518911](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/47069518911)，游戏代码提交 `ddda5d375a502df9aad56c76d88d5ffdd9129f9c`。导出的 `LCG-P05_INTERNAL_TEST_ONLY.exe` 大小 108,024,048 bytes，SHA-256 为 `f2ede65540d13b637b9e6b8b0eeeb23f57f95b427f5541c27eaf711571e0c4b5`；人工提取后复算与 CI 一致。仅为内部实机测试，尚未宣称公开出售。
- **实际游戏缺陷修复：** [提交 b5e18ea](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/commit/b5e18ea4e249d38958d4064c05198e617eb5e943) 修复 F1 帮助页面遮挡世界时，角色移动停止但营业时间继续增加的流程不一致；统一世界暂停与 NPC 动画的 UI 遮挡判断。[提交 ddda5d3](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/commit/ddda5d375a502df9aad56c76d88d5ffdd9129f9c) 为 F1、健康、隐私和日结页面增加原生 QA 回归测试；新版 Windows 运行中该 suite PASS。
- **视觉抽查：** [Windows capture run 47069493078](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/47069493078) PASS。已提取并查看 10 张截图：菜单、720p/1080p 店铺、帮助、设置、高对比度、健康与隐私页面、经营事件与结果。抽查未观察到明显的黑屏/重大 UI 遮挡；不是实机 NPC 行走、声卡、持续操作证明。
- **Linux 跨平台诊断仍 FAILED（必须保留失败状态）：** 旧 Linux 使用 headless Dummy Renderer 时的模型贴图导入报 `texture_2d_get`；现改用 Xvfb/GL 严格运行 [run 47069661234](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/47069661234)，**23/23 Godot 套件 PASS，但导入阶段仍有 4 条 VK_KHR_surface 扩展错误**，因此该 Linux 工作流整体仍 FAIL，不能冒称全平台 QA 完成。目标发行平台为 Windows，Windows 独立测试全通过；Linux 诊断失败需要单独追踪，并非证明 Windows 包有同样错误。
- **正式收费发布仍需** 玩家真实 Windows 电脑操作/声音/存档复核，游戏名称/Logo 的商业风险确认、最终商品页面及实际销售账户资格。不要把内部测试 EXE 上传为零售版；试玩后如发现高严重级 Bug，须修复并重新构建。

**日期：2026-11-23｜只维护一份游戏｜一次买断、离线游玩、不含广告及游戏内购买｜尚未允许公开售卖。**
本文件优先于早期 `v0.16.x` 历史状态报告。成功的自动化测试不等于真实用户验收；未测试项目必须保留 NOT TESTED。

## 已实际完成的自动化证据
| 检查内容 | 结果 | 证据及适用范围 |
|---|---|---|
| Windows Godot 4.4.1 引擎导入、23/23 原生脚本、打包 EXE 与来源文件之外启动 | **PASS** | [Windows 成功工作流](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/45132214635)，使用已发布的 INTERNAL TEST ONLY。 |
| 10 张真实 Godot 画面、纹理和退出时 GLES3 清理 | **PASS** | [Windows 视觉工作流](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/45132214612)；覆盖 720p/1080p、设置、健康提示、隐私、经营事件。不代表不同实体电脑都能正确显示。 |
| 游戏真正 `_save_game`，独立进程关闭后新进程 `_load_game` | **PASS** | [Windows 独立临时账户测试](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/45152027895)；恢复 $137、第四天、商品数量与价格、临时存箱数及邻里好感；sandbox 路径隔离，不读取用户存档。 |
| 既有 .pending/.bak/坏档案保护 | **PASS — 自动化测试** | `tests/qa_v0163_save_recovery.gd` 以及上述 Windows 原生运行；实际断电和普通家庭电脑上的持久性仍需人工测试。 |
| 4 首背景音乐与其 CC0 作者原始 OGG 逐字节比对 | **4/4 PASS** | [音乐原件 SHA-256 工作流](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/45151817068) 和 [完整记录](MUSIC_ORIGINAL_BYTES_VERIFIED_2026-11-23.md)；官方作者页面 https://opengameart.org/content/short-loops-background-music-pack。 |
| 8 个游戏 OGG 音频在 Godot 可加载 | **PASS — 文件导入** | Windows [音频诊断](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/45152027895)；不是声卡试听结果。 |
| Godot 本机英文语音技术能力 | **AVAILABLE IN CI** | 云端 Windows 可检测到两种英文系统语音；游戏开启 `audio/general/text_to_speech=true`；不表示所有电脑都安装了声音、音量正常、低阅读年龄玩家能够理解。 |
| 四种画面尺寸的 Windows CI 帧时间 | **MEASURED, NOT A PLAYER PERFORMANCE PASS** | 1024×768 平均约 22.6 wall-FPS；1280×720 约 14.4；1366×768 约 13.8；1920×1080 约 7.4；每个尺寸 90 帧。**这台云端机器使用 Microsoft Basic Render Driver 软件渲染而非游戏显卡**，不能用这些数值当作玩家的最低或推荐电脑配置，也不能直接宣称游戏优化达标。 |

## 尚未通过的发行关口
**P0 / REQUIRED HUMAN SIGN-OFF**
- [ ] 在一台真实 Windows 笔记本或台式电脑上双击最新版 EXE；确认正常出现窗口、字幕、3D 材质、无防病毒误报和崩溃。
- [ ] 测试至少 1280×720 和 1920×1080，观察文字裁切、图标尺寸、颜色、明暗；录屏且填写真实 GPU、CPU、RAM、Windows 版本和 FPS，特别检查低端机器。
- [ ] 用真人键盘鼠标走动、旋转镜头、E 放货、Tab 开经营桌、选择商品/定价/完成销售，走访九个货架；测试菜单 Tab、Shift+Tab、Esc、F1，遇到故障须留下复现步骤。
- [ ] 观察六款顾客模型、idle/walk/reach/reject 等动作、路径、碰撞、商品与桌椅互相穿透。
- [ ] 真实试听四首背景音乐和点击／脚步／销售音效，调整主音量、音乐、效果音到 0 和 100%；要求无明显爆音或完全静音。
- [ ] 安装英文 OS voice 的玩家在事件页实际点击扬声器并听清两个选项；没有 OS voice 时检查按钮禁用后仍能完全操作。
- [ ] 正常保存、退出、重启，再测试关闭窗口 X/Alt+F4；仅用**临时测试存档**检查备份与损坏数据，绝不可试坏真实玩家存档。
- [ ] 找愿意参与的低阅读能力用户／儿童在家长允许和监督下尝试图示事件，记录能否无需读懂英文作出选择；目前不能宣传“完全不识字也能独立玩完整游戏”。
- [ ] 真实玩家光敏、动态与舒适性体验；自动化没有办法取得完整光敏安全认证。
- [ ] 找回 Mini Shop 2.1 原始原色板或清楚核实合法替代方案；目前只证明部分材质兼容，并不能冒充完全同色。
- [ ] 核查 `Old Things, New Days` 和 `Little Cozy Games` 在准备售卖的国家或地区的商标/近似名称；不要把普通网络搜索当成完整商标清查。

## 买断制上架：不花钱先准备，不擅自发布
- 候选低起步费用渠道：**itch.io Paid**，项目要选择 **Paid** 并设最低价格，不要误选可零付款下载的 `Donate/0`，否则无法保证一次买断才能下载。官方：https://itch.io/docs/creators/pricing 。
- 付款资料和税务须依法如实填写。发行人应当符合官方账户条款：成年，或具备合法的父母/监护人同意并有能力订立协议。支付平台也有独立要求，不能绕过身份验证。官方：https://itch.io/docs/legal/terms 及 https://itch.io/docs/creators/payments 。
- **Steam 不是零启动费用**：每款新作品 US$100 Steam Direct，另有首发等待和 Coming Soon 要求。只有在真人测试、名称和授权确认、发行账户可行时再考虑，不需要现在付款。官方：https://partner.steamgames.com/doc/gettingstarted/appfee 及 https://partner.steamgames.com/doc/gettingstarted/onboarding 。
- 马来西亚 MyIPO 说明原创版权通常自动产生，不以先行版权登记作为存在条件；**版权和商标是不同问题**，且商店账户/税务是否需登记经营身份必须根据发行地与个人情况确认。官方：https://www.myipo.gov.my/faq/ 和 https://www.myipo.gov.my/search-trademark/ 。
- 官方 WIPO 商标查询：https://www.wipo.int/en/web/global-brand-database/index 。网页搜索不是商标法律意见。
- 尚未建立商品页面、未登录卖家账户、未提交身份资料、未付款、未上传零售 EXE、未开启售卖。
- 当前 Windows EXE 仍是 **INTERNAL TEST ONLY**；不要直接上传作为正式商品。店铺截图、最低电脑配置、语言与无障碍标签只填写**真实验证**结果。

## 商店风格和成本纪律
- 一次买断 / 单人离线 / 无联网玩家账户、广告、抽奖付费和订阅（工程检查不等于完整安全审计）。
- 保留 27 件商品、六种类别、九货架、已有存档与经营决策；七种真实生活事件属于现有游戏的一部分，不再为了增加版本号扩建系统。
- 修 bug 必须有复现步骤和回归测试；任何改变二进制的代码需重新跑 23/23 Windows 和截图，然后更新 Drive **同一个 LATEST ZIP/EXE**。历史备份保留，不重复购买素材。
- 未获得至少一台真实玩家 Windows 完整验收与素材/名称/商店确认之前：**RELEASE READY = NO**。

## 实机验收执行表（新增入口）
已提供可直接填写的 [Real Windows Player Acceptance Form](REAL_WINDOWS_PLAYER_SIGNOFF_FORM.md)，包含 12 项实际操作、截图及硬件信息、失败复现、零售发行签字门槛。**所有人工测试初始均为 NOT TESTED**，不能因生成表格而改变发行状态。

2026-11-23 复核：Windows 验证工作流 [45153165346](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/45153165346) 成功；另一个较早提交上的 Native QA 工作流 [45153075961](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/45153075961) 失败。两者是不同 SHA、不同工作流，不能混同；当前没有额外的真人电脑通过证据。

## 版权与原创性复核（2026-11-23；**不等于法律无争议证书**）
核对实际来源账本 `licenses/USED_ASSET_PROVENANCE.csv`：当前登记 **142** 项媒体，不再用早期只覆盖 115 项的 `documentation/CURRENT_RIGHTS_AUDIT.json` 判定全部素材已经过审。按账本的 author 列分组：**Kenney 98、Poly Pizza 的 Isa/Kay Lousberg 14、hernandack 音乐 4、Little Cozy Games 项目自制/AI 辅助/派生记录 26**。这些是项目声明和追踪数据，不是独立的法律权属证书。

当前来源追踪级别汇总：69 条原 ZIP 文件成员精确哈希；26 条经过验证父文件的项目衍生；14 条项目内制作或溯源检查；10 条固定 CC0 镜像 Git blob 对应但未与原创 ZIP 做逐字节比较；10 条项目生成素材；7 条经原 FBX 嵌入贴图精确比较；4 条 OpenGameArt 音乐与原站精确匹配；2 条 AI 辅助品牌来源由拥有者确认、**商标审查未完成**。上述八种级别合计 142，不代表每项都具有同等级的独立原始证据。与原账本不一致的老版报告须作为历史记录处理。

Kenney 素材页面授权说明：https://kenney.nl/support；Poly Pizza 样例来源：https://poly.pizza/bundle/Homely-House-Set-zECUN0FUzz；OpenGameArt 音乐：https://opengameart.org/content/short-loops-background-music-pack。CC0 主要涉及版权许可；**不自动解决品牌、商标、肖像、其他第三人权利**：https://creativecommons.org/publicdomain/zero/1.0/deed.en 。

**关于“相同玩法=抄袭”**：玩法概念、程序方法本身通常不受版权垄断，具体的美术、音乐、对白、源码及足够独创性的表达可能受保护。参见 https://www.myipo.gov.my/copyright-basic/ 和 https://www.copyright.gov/register/tx-games.html 。**没有完成与具体竞品的逐镜头、素材、剧情、UI/美术与代码相似性审核**；不能声明“完全不可能涉嫌侵权”，也不能从同类型机制就断定“抄袭”。

仍待核实：`Old Things, New Days` 游戏名称、`Little Cozy Games` 工作室名称和 Logo 在目标销售地相关商品服务类别的相同或近似商标。项目此前精确字符串的一般网页搜索仅是初筛；**未完成 MyIPO/WIPO/USPTO 等官方商标库的全面商标查询或法律意见**。参考：https://www.myipo.gov.my/search-trademark/ 和 https://www.wipo.int/en/web/global-brand-database/index 。未取得最终结论前零售权限依旧 **NO**。

**账户/支付资料是另一条关口**：账号存在不代表卖家身份、付款处理、税务或发行资格已经全部完成；各平台应各自确认，不能用错误国家或身份字段绕过验证。任何实际付款发布应取得发行人明确同意，并遵循适用平台年龄/监护与支付条款。
