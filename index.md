---
header: images/school.webp
header-dark: true
header-opacity: 0.62
header-position: 50% 12%
header-transform: scale(1.04)
---

<h1 class="sr-only">{{ site.title }}</h1>

## 实验室简介

<div class="lab-intro-layout">
  <div class="lab-intro">
    <p>NEU-ModelBest 数据智能联合实验室依托东北大学计算机科学与工程学院计算机科学系建设，由东北大学与面壁智能共建，刘正皓副教授牵头组建，于戈教授、谷峪教授共同指导。刘正皓同时担任辽宁省数字化装备综合信息处理系统重点实验室副主任，团队是该重点实验室的重要组成力量。</p>
    <p>实验室关心的核心问题是：当大模型面对网页、论文、报表、扫描件这类真实、杂乱、跨模态的外部知识时，怎样才能"查得准、读得懂、答得对"。围绕这一目标，实验室形成了三个相互支撑的研究方向——多源知识指导的语义相关性建模、视觉语义增强的多模态文档理解、内外源知识协同的检索增强生成；研究方式上既做模型与算法，也做数据合成、评测基准和开源系统，让成果能真正走出论文、落到系统里。</p>
    <p>代表性成果包括：TREC-COVID 文档级检索评测中，实验室方法在无人工干预组排名第一（共 25 支队伍），相关技术被微软应用于线上生物医学检索系统；提出的 VisRAG 是首个端到端文档 RAG 框架，相关研究支持了 Qwen-VL 系列模型的训练与评测；联合清华大学与面壁智能研发 MiniCPM 的检索增强组件，发布时在 MTEB 中文检索榜单排名第一，模型在 Hugging Face 累计下载超过 38 万次；基于 MCP 的开源框架 UltraRAG 与数字员工系统 StaffDeck 合计获得 7,800 余个 GitHub 星标；与阿里巴巴合作构建的用户视图流建模方法已落地 ATA 平台的搜索场景，检索准确性提升 2.4%，并应用于千问办公与 Qwen 基模的训练和评测。</p>
    <p>实验室现主持国家自然科学基金面上项目、青年项目以及国防重点课题、中国科协青年人才托举工程、中国博士后科学基金等国家级项目 5 项，承担阿里巴巴、面壁智能、智源、沈阳自动化研究所等校企与院所合作项目 7 项，并获批中组部专项研究生招生计划；培养的研究生多次获得辽宁省优秀硕士论文等荣誉。实验室长期与清华大学孙茂松、刘洋、刘知远三位教授的课题组，以及启元实验室保持紧密合作，形成产学研深度融合的科研团队。</p>
  </div>
  <div class="lab-stats">
    <div><b>{{ site.data.paper_stats.total }}</b><span>顶级会议与期刊论文，含 {{ site.data.paper_stats.ccf_a }} 篇 CCF-A</span></div>
    <div><b>7,800+</b><span>UltraRAG 等开源项目 GitHub Stars</span></div>
    <div><b>38 万+</b><span>MiniCPM-RAG 模型下载</span></div>
    <div><b>#1</b><span>TREC-COVID 文档检索评测</span></div>
  </div>
</div>

<!-- section break -->

## 联合实验室与产学研合作

NEU-ModelBest 数据智能联合实验室由东北大学与面壁智能于 2026 年 7 月正式签约共建，清华大学 NLP 实验室共同参与建设，是实验室打通"论文—系统—产品"闭环的主要载体：实验室负责检索增强与知识增强的核心算法，合作方提供模型训练、端侧部署与真实业务场景，成果以开源框架、模型组件和企业系统三种形态交付。

<div class="lab-partners">
  <div class="lab-partner">
    <span class="lab-partner-tag is-joint">共建单位</span>
    <h3>面壁智能</h3>
    <p>联合共建数据智能联合实验室。合作产出包括 MiniCPM 端侧大模型的检索增强生成组件、基于 MCP 的 RAG 开源框架 UltraRAG，以及面向企业场景的数字员工系统 StaffDeck。</p>
  </div>
  <div class="lab-partner">
    <span class="lab-partner-tag is-joint">共建单位</span>
    <h3>清华大学 NLP 实验室</h3>
    <p>与孙茂松、刘洋、刘知远三位教授的课题组共同建设实验室研究团队，在检索增强、预训练语言模型与端侧模型方向联合发表论文、共建开源项目；刘正皓为清华大学自然语言处理实验室客座研究员。</p>
  </div>
  <div class="lab-partner">
    <span class="lab-partner-tag is-strategic">战略合作</span>
    <h3>启元实验室</h3>
    <p>已承担启元实验室的合作项目，并围绕知识增强与评测方向提供长期技术服务与战略支撑，是实验室承接国家任务、推动技术落地的重要合作方。</p>
  </div>
  <div class="lab-partner">
    <span class="lab-partner-tag is-transfer">产学研转化</span>
    <h3>阿里巴巴</h3>
    <p>用户视图流建模方法已落地阿里巴巴技术协会（ATA）平台的搜索场景，检索准确性提升 2.4%；相关研究进一步应用于千问办公以及 Qwen 基模的训练与评测，并通过阿里巴巴创新研究计划（AIR）、企业联合基金持续开展长文档版面分析与表格智能体方向合作。</p>
  </div>
</div>

<!-- section break -->

## 承研项目

实验室现主持国家自然科学基金面上项目、青年项目以及国防重点课题、中国科协青年人才托举工程、中国博士后科学基金等国家级项目 5 项，承担阿里巴巴、面壁智能、智源、沈阳自动化研究所等校企与院所合作项目 7 项，覆盖检索增强智能体、多模态文档理解、低比特模型架构与企业数字员工等方向。

{% include button.html text="查看全部承研项目 →" link="grants" style="link" %}

<!-- section break -->

<!-- section break -->

## 最新动态

{% assign news_pinned = site.posts | where: "pinned", true | sort: "date" | reverse %}
{% assign news_rest = site.posts | where_exp: "p", "p.pinned != true" | sort: "date" | reverse %}

{% for post in news_pinned limit:1 %}{% include post-excerpt.html lookup=post.slug %}{% endfor %}
{% for post in news_rest limit:2 %}{% include post-excerpt.html lookup=post.slug %}{% endfor %}

<details class="lab-more">
<summary>展开更早的动态</summary>
{% for post in news_rest offset:2 limit:6 %}{% include post-excerpt.html lookup=post.slug %}{% endfor %}
</details>

{% include button.html text="查看全部动态 →" link="news" style="link" %}

<!-- section break -->

## 亮点工作

<div class="highlight-videos">
  <figure class="highlight-video">
    <video controls playsinline preload="metadata" poster="{{ '/images/videos/ultrarag.jpg' | relative_url }}">
      <source src="{{ '/assets/videos/ultrarag.mp4' | relative_url }}" type="video/mp4">
      您的浏览器不支持视频播放。
    </video>
    <figcaption><span class="highlight-video-title">UltraRAG</span><span class="highlight-video-desc">基于 MCP 的 RAG 开源框架：可视化拖拽搭建检索增强流水线</span></figcaption>
  </figure>
  <figure class="highlight-video">
    <video controls playsinline preload="metadata" poster="{{ '/images/videos/staffdeck.jpg' | relative_url }}">
      <source src="{{ '/assets/videos/staffdeck.mp4' | relative_url }}" type="video/mp4">
      您的浏览器不支持视频播放。
    </video>
    <figcaption><span class="highlight-video-title">StaffDeck</span><span class="highlight-video-desc">企业数字员工系统：岗位能力、知识库与定时任务一体执行</span></figcaption>
  </figure>
</div>

<div class="highlight-grid">
{% include list.html data="citations" component="citation" filters="featured: ^true$" style="rich" %}
</div>
