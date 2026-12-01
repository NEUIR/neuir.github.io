---
title: 开源项目
nav:
  order: 5
---

# {% include icon.html icon="fa-solid fa-wrench" %}开源项目

实验室与清华大学 THUNLP、OpenBMB、面壁智能联合推出的三个代表项目，公众号上有完整解读：

<div class="press-grid">
  <a class="press-card" href="https://mp.weixin.qq.com/s/OEQupVKvvv3WEu4hun0x4A" target="_blank" rel="noopener">
    <span class="press-tag">公众号解读</span>
    <h2>UltraRAG</h2>
    <p>首个基于 MCP 的轻量级 RAG 框架，把检索、生成等核心组件标准化为独立服务，用 YAML 编排复杂工作流。</p>
    <span class="press-more">阅读原文<span aria-hidden="true">→</span></span>
  </a>
  <a class="press-card" href="https://mp.weixin.qq.com/s/axYQOKjYUZKbQnO7UTkjSQ" target="_blank" rel="noopener">
    <span class="press-tag">公众号解读</span>
    <h2>MiniCPM-RAG</h2>
    <p>面向端侧大模型的检索增强组件，发布时在 MTEB 中文检索榜单排名第一，模型累计下载超过 38 万次。</p>
    <span class="press-more">阅读原文<span aria-hidden="true">→</span></span>
  </a>
  <a class="press-card" href="https://mp.weixin.qq.com/s/grtBRNtN5vIpaVwKl8vaeQ" target="_blank" rel="noopener">
    <span class="press-tag">公众号解读</span>
    <h2>StaffDeck</h2>
    <p>面向企业的数字员工平台，把专业经验、业务流程和决策标准沉淀为可持续运行、可追溯的数字员工。</p>
    <span class="press-more">阅读原文<span aria-hidden="true">→</span></span>
  </a>
</div>

<div class="project-list">
  {% include list.html component="project" data="projects" %}
</div>

{% comment %}

## ACL

{% include list.html component="card" data="projects" filters="group: ACL" %}

{% include section.html %}

## SIGIR

{% include list.html component="card" data="projects" filters="group: SIGIR" %}

{% include section.html %}

## ICLR

{% include list.html component="card" data="projects" filters="group: ICLR" %}

{% include section.html %}

## TOIS

{% include list.html component="card" data="projects" filters="group: TOIS" %}

{% include section.html %}

## CCL

{% include list.html component="card" data="projects" filters="group: CCL" %}

{% include section.html %}

## CIKM

{% include list.html component="card" data="projects" filters="group: CIKM" %}

{% include section.html %}

## EMNLP

{% include list.html component="card" data="projects" filters="group: EMNLP" %}

{% include section.html %}

## NAACL

{% include list.html component="card" data="projects" filters="group: NAACL" %}

{% include section.html %}

## COLING

{% include list.html component="card" data="projects" filters="group: COLING" %}

{% include section.html %}

## 待分类

{% include list.html component="card" data="projects" filters="group: TBD" %}

{% include section.html %}

## 更多项目

{% include list.html component="card" data="projects" filters="group: " %}

{% endcomment %}
