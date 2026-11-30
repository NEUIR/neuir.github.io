---
title: 最新动态
nav:
  order: 6
---

# {% include icon.html icon="fa-solid fa-feather-pointed" %}最新动态

{% assign news_years = site.posts | group_by_exp: "post", "post.date | date: '%Y'" %}
{% for year in news_years %}
<section class="news-year" aria-labelledby="news-year-{{ year.name }}">
  <h2 class="news-year-title" id="news-year-{{ year.name }}">{{ year.name }} 年<span>{{ year.items.size }} 条</span></h2>
  <div class="news-list">
    {% for post in year.items %}{% include news-row.html lookup=post.slug %}{% endfor %}
  </div>
</section>
{% endfor %}
