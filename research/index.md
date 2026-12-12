---
title: 论文发表
nav:
  order: 1
---

# {% include icon.html icon="fa-solid fa-microscope" %}论文发表

实验室围绕语义相关性建模、视觉语义增强的文档理解、内外源知识协同的检索增强生成三个方向持续产出研究成果。{{ site.data.paper_stats.year_from }} 年以来累计发表论文 {{ site.data.paper_stats.published }} 篇，其中 CCF-A 类 {{ site.data.paper_stats.ccf_a }} 篇，覆盖 ACL、EMNLP、NAACL、NeurIPS、ICML、ICLR、AAAI、SIGIR、KDD、WWW、ACM MM 等自然语言处理、信息检索与机器学习领域的重要会议。列表也收录已录用论文、预印本和技术报告，并标明对应状态。

<div class="pub-stats">
  <div><b>{{ site.data.paper_stats.published }}</b><span>篇已发表论文</span></div>
  <div><b>{{ site.data.paper_stats.ccf_a }}</b><span>篇已发表 CCF-A</span></div>
  <div><b>{{ site.data.paper_stats.journal }}</b><span>篇期刊论文</span></div>
  <div><b>{{ site.data.paper_stats.total }}</b><span>条收录成果</span></div>
</div>

{% include search-box.html %}

{% include search-info.html %}

{% assign papers = site.data.citations | sort: "date" | reverse %}
{% assign paper_years = papers | group_by_exp: "paper", "paper.date | date: '%Y'" %}

<div class="pub-jump" role="navigation" aria-label="按年份跳转">
  {% for year in paper_years %}
    <a href="#pub-year-{{ year.name }}">{{ year.name }}<span class="sr-only"> 年，</span><span>{{ year.items.size }}</span><span class="sr-only"> 篇</span></a>
  {% endfor %}
</div>

<div id="paper-results">

{% for year in paper_years %}
{% assign year_papers = year.items | sort: "sort_key" %}
<section class="pub-year" data-year-group aria-labelledby="pub-year-{{ year.name }}">
  <h2 class="pub-year-title" id="pub-year-{{ year.name }}">{{ year.name }} 年 <span>{{ year.items.size }} 篇</span></h2>
  <div class="pub-list">
    {% for paper in year_papers %}{% include citation.html item=paper style="rich" %}{% endfor %}
  </div>
</section>
{% endfor %}

</div>
