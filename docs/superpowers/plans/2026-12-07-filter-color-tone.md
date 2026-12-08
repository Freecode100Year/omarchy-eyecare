# 屏幕滤镜颜色计算修正实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 在线性 RGB 中运行屏幕滤镜，消除色调和亮度偏差。

**Architecture:** 在现有 GLSL 着色器中加入 sRGB 解码/编码，并将所有滤镜运算放在线性 RGB 空间。保持外部接口、强度和 Alpha 行为。

**Tech Stack:** GLSL 3.00 ES。

**Spec:** `docs/superpowers/specs/2026-12-07-filter-color-tone-design.md`

## Global Constraints

- 不增加依赖，不改变滤镜菜单、目标色或强度。
- 输出颜色在写入 framebuffer 前编码为 sRGB。

## Review Focus

- sRGB 分段转换阈值和指数必须正确。
- 混合强度在滤镜结果编码前应用，避免在两个颜色空间中混合。
- Alpha 通道保持采样值。

### Task 1: 修复着色器颜色空间

**Files:**
- Modify: `shaders/filter.frag.in`

- [ ] 添加 GLSL sRGB 到线性 RGB 及线性 RGB 到 sRGB 的分段转换函数。
- [ ] 在线性 RGB 中进行灰阶、绿色和色盲滤镜计算；先在线性空间按强度混合，再将结果编码为 sRGB 并保留原 Alpha。
- [ ] 静态检查滤镜分支、混合和最终输出的数据流，并确认差异只涉及着色器与设计文档。
- [ ] 提交修复并推送至 `main`。
