---
title: 团队成员
nav:
  order: 4
---

# {% include icon.html icon="fa-solid fa-users" %}团队成员

实验室由刘正皓副教授牵头，于戈教授、谷峪教授共同指导，与清华大学 NLP 实验室、面壁智能的研究团队保持常态化合作。团队有博士研究生 {{ site.data.team_stats.phd }} 人、硕士研究生 {{ site.data.team_stats.ms }} 人（含待入学成员），已毕业的硕士与本科成员 {{ site.data.team_stats.alumni }} 人。

## 指导教师

<div class="faculty-card">
  <img class="faculty-photo" src="{{ '/images/thumbnails/headshots/zhenghao_liu-360.webp' | relative_url }}" alt="刘正皓" width="360" height="360" loading="lazy" decoding="async">
  <div class="faculty-body">
    <h3><span class="faculty-name">刘正皓</span><span class="faculty-role">副教授 · 实验室负责人</span></h3>
    <p>东北大学计算机科学与工程学院副教授，NEU-ModelBest 数据智能联合实验室负责人。主持国家自然科学基金面上项目、青年项目以及国防重点课题、中国科协青年人才托举工程、中国博士后科学基金等国家级项目 5 项，以及阿里巴巴、面壁智能、智源、沈阳自动化研究所等校企与院所合作项目 7 项。</p>
    <p class="faculty-focus">研究方向：语义相关性建模 · 视觉语义增强的文档理解 · 内外源知识协同的检索增强生成</p>
    <div class="faculty-links">
      <a href="https://edwardzh.github.io" target="_blank" rel="noopener">个人主页</a>
      <a href="mailto:liuzhenghao@mail.neu.edu.cn">liuzhenghao@mail.neu.edu.cn</a>
    </div>
  </div>
</div>

## 合作导师

<div class="member-grid member-grid-faculty">
{% include list.html data="members" component="portrait" filters="role: co" %}
</div>

## 博士研究生

<div class="member-grid" data-member-role="phd">
{% include list.html data="members" component="portrait" filters="role: phd" %}
</div>

## 硕士研究生

<div class="member-grid" data-member-role="ms">
{% include list.html data="members" component="portrait" filters="role: ms" %}
</div>

{% assign joint_members = site.members | where: "role", "joint" %}
{% if joint_members.size > 0 %}
## 联合培养研究生

<div class="member-grid" data-member-role="joint">
{% include list.html data="members" component="portrait" filters="role: joint" %}
</div>
{% endif %}

## 往届成员

以下为已毕业的硕士与本科成员，按入学年份排序。

{% include alumni-table.html %}
