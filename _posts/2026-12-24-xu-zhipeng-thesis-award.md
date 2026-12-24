---
title: 祝贺徐志鹏学位论文获评东北大学优秀硕士学位论文
date: 2026-12-24
---

近日，东北大学公布 2026 年优秀博士、硕士学位论文评选结果，实验室硕士研究生**徐志鹏**的学位论文《面向高效知识获取与利用的检索增强问答系统研究与实现》获评**东北大学优秀硕士学位论文（实践成果）**，指导教师为刘正皓副教授。热烈祝贺！

{%
  include figure.html
  image="images/posts/2026-12-24-xzp-thesis-award/award-list.webp"
  width="740"
  height="125"
  caption="东北大学 2026 年优秀硕士学位论文评选公示名单（附件 6，序号 69）。"
%}

## 研究背景：检索增强问答要解决什么问题

检索增强生成（RAG）通过接入外部知识库补充背景信息、更新模型的参数知识，用以降低大模型幻觉、提升回答的真实性与实时性。现有系统仍存在两方面不足：

- **实时性与噪声的矛盾**：专有数据库存在滞后性，RAG 系统缺乏实时性；而引入在线搜索引擎的 RAG 在带入网络知识的同时也带入网页噪声，反而损害问答性能。
- **知识利用不充分**：大模型在现有 RAG 中常被视为被动的信息接受者，仅依据检索内容推理，忽略自身参数知识；模型在检索增强过程中如何利用外界信息，仍缺乏清晰建模。

代表性方法也各有局限：Self-RAG 训练端到端模型自主判断检索内容是否相关，但会严重破坏泛化能力，域外性能甚至低于直接问答；Corrective-RAG（CRAG）做更细粒度的相关性判断与检索重排并引入网络搜索，网页噪声也拖累了最终结果。

## 研究路线

论文围绕三个递进的研究点展开：优化基于网页的知识获取流程、强化大模型的知识分析与理解能力、构建开放领域检索增强问答原型系统。

{%
  include figure.html
  image="images/posts/2026-12-24-xzp-thesis-award/research-roadmap.webp"
  width="1080"
  height="466"
  caption="论文研究路线：三个研究点由研究问题、研究内容到方法实现递进展开。"
%}

## 研究点一：基于神经网络的网页关键内容获取（NeuScraper）

网页日趋复杂且缺乏完全标准化，基于规则的抽取方法需要不断更新底层代码来适配页面布局，也容易被非规范结构误导。论文提出基于神经网络的网页关键内容获取方法：**整合 HTML 语义与布局信息，沿 HTML DOM 树结构对网页文本序列建模**，使用浅层神经网络标记网页中的主要内容。

{%
  include figure.html
  image="images/posts/2026-12-24-xzp-thesis-award/neuscraper.webp"
  width="764"
  height="788"
  caption="NeuScraper：沿 HTML DOM 树建模网页文本序列，由浅层神经网络标记关键内容。"
%}

实验表明，该方法在微软网页内容提取排行榜上处于最先进水平；使用该方法处理网络数据用于模型预训练，模型质量最佳。相关工作整理为 **ACL 2024** 主会论文，徐志鹏为第一作者，开源仓库获 200 余个 Star。

## 研究点二：基于认知理论的大模型知识整合与利用（THINKNOTE）

针对模型被动接受检索信息的问题，论文引入建构主义认知学习理论，把人类"同化—适应"的认知过程显式建模为一条智能体工作流。

{%
  include figure.html
  image="images/posts/2026-12-24-xzp-thesis-award/thinknote-workflow.webp"
  width="1080"
  height="301"
  caption="THINKNOTE 三智能体工作流：AgentQ 自我审查 → AgentKA 知识同化 → AgentTA 思维适应。"
%}

以"歌曲《Missing My Baby》表演者的配偶是谁"为例，系统先拆解出"需确定表演者及其配偶"，再从检索内容中定位表演者 Selena，最终综合得出其配偶为 Chris Pérez。

{%
  include figure.html
  image="images/posts/2026-12-24-xzp-thesis-award/thinknote-results.webp"
  width="1080"
  height="759"
  caption="THINKNOTE 在多个知识密集型问答基准上与各基线的整体性能对比。"
%}

在多个领域、多种类型的开放域问答基准上，THINKNOTE 对比 Direct QA、CoT、Vanilla RAG、Self-RAG、Chain-of-Note 等基线，在多数指标上取得领先；模拟人类认知行为的过程激活了大模型网络层之间的信息流，提升了知识适应性与噪声鲁棒性。相关工作发表于 **EACL**，徐志鹏为第一作者并作口头报告。

## 硕士期间科研成果

1. **Cleaner Pretraining Corpus Curation with Neural Web Scraping**，ACL（CCF-A 类）主会，第一作者，Meta 满分。
2. **Enhancing Knowledge Integration and Utilization of Large Language Models via Constructivist Cognition Modeling**，EACL (Findings)，第一作者。
3. **Enhancing the Patent Matching Capability of Large Language Models via the Memory Graph**，SIGIR（CCF-A 类）主会，共同一作。
4. **UNIKIE-BENCH: Benchmarking Large Multimodal Models for Key Information Extraction in Visual Documents**，ACL（CCF-A 类）主会，第一作者。
5. **Mitigating Judgment Preference Bias in Large Language Models through Group-Based Polling**，ACL (Findings)，共同一作。
6. **ReAlign: Optimizing the Visual Document Retriever with Reasoning-Guided Fine-Grained Alignment**，SIGIR（CCF-A 类）主会，共同一作。
7. **Mixture-of-Retrieval Experts for Reasoning-Guided Multimodal Knowledge Exploitation**，SIGIR（CCF-A 类）主会，共同一作。
8. **Learning Refined Document Representations for Dense Retrieval via Deliberate Thinking**，SIGIR-AP 主会，共同一作。

祝贺徐志鹏同学，也感谢各位合作者的共同努力。实验室将持续在信息检索、大模型以及智能体方向深耕。

完整报道见[公众号原文](https://mp.weixin.qq.com/s/qEbtvkB92ZFHH321fKfdRA)。