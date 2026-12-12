# 1.2 像素美术包：落地记录与验收口径

本页记录 2026-12-12 这批「自制像素包」是怎么落的、验了什么、还差什么，
避免下一个人再从对话记录里找结论。

## 1. 落了什么

| 优先级 | 项 | 状态 | 落点 |
|---|---|---|---|
| 1 | 失控城区地面/墙体 | 完成 | `assets/art_1_2/floor_city.png`、`wall_city.png` 平铺进 `MAP` 与 `wall_rects` |
| 1 | 工业区地面/墙体 | 完成 | `floor_industrial.png`、`wall_industrial.png` |
| 1 | 工业设施与环境装饰 | 完成 | 6 张道具（木箱/油桶/管道/通风口/碎石/警示牌），房间内 10 个空地锚点 |
| 2 | 两个 Boss 像素主体 | 完成 | `boss_furnace_overseer.png`、`boss_warden_zero_ai.png`，96×96，3.1 倍近邻放大 |
| 2 | Boss 攻击动画与技能特效 | 未做 | 仍用原有矢量特效（`vfx_play`），没有针对新立绘重做分解 |
| 3 | 佩施塔 / 拉普兰德完整动画 | 未做 | 仍是 `art.gd` 的 6 帧图集（待机/待机/攻击/技能/受击/行走），无死亡帧、无第二行走帧 |
| 4 | 六类设施独立外观 | 完成 | `facility_*.png`，已用压暗、失败红叉、激活光环保留 |
| 5 | UI 统一风格 | 部分 | `panel_shape()` 改用按钮同款九宫格贴图；图标仍用旧的 `ui_tex`，没有重画 |

## 2. 为什么是「代码自制」而不是外包稿

仓库里没有现成的地图/Boss/设施位图，也不能拉网图。所以这 18 张全部由
`tools/art_1_2/gen_art.py` 用 PIL 逐像素写出来：固定 seed、可重跑、无第三方素材、
无 AI 生成，许可干净（见 `docs/ASSET_LICENSES.md`）。

它达到了「有独立形状、有主题色、美术风格统一」的最低交付，但达不到美术外包的角色立绘
水准，所以不能当成「最终美术」结案。

## 3. 验收证据

- `tests/art_1_2_regression.gd`：74 断言（18 张贴图存在 / 尺寸 / 有像素、缺图返回 null、
  目录与登记表一致、缓存命中）。
- CI `PixelSurvivor 1.2 art pack check`：`success`，`ART 1.2 PASS: 74 assertions`
  （commit `e094374`）。
- CI `godot-validation`：62 步游玩回归，在本批之前的 `e286b66` 为 `success`；本批的
  63 步版本待跑（见第 4 节）。
- 本机 `godot --headless` 导入与启动无 script error；`city_route` 709 断言、`trial_content` 6 项均 PASS。

## 4. 还差一步：把美术检查挂进主回归

`godot-validation.yml` 的 63 步版本本应在 `art(1.2)` 提交里生效，但那个提交是
`GITHUB_TOKEN` 推的，GitHub 不会为 token 推送再触发 workflow，所以主回归没跑。
美术检查已独立为 `art-1-2-art-check.yml` 并在跑，主回归的下一次刷新会覆盖本批代码。

## 5. 真机还要看什么

- 地面颗粒在 640×360 下是否过脏、墙面接缝是否明显；
- 道具是否挡路或与设施重叠（现在只避开墙体，没有避让设施位）；
- Boss 放大后边缘是否过硬、假身半透明是否还能看出是假身；
- 九宫格面板在窄弹窗里拉伸是否变形。
