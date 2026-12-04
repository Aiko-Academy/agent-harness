# Dimensionner une factory team : équipe humaine et équipe d'agents IA

Recherche aux sources du 2026-10-22, demandée par le propriétaire (« market search » forums et GitHub). Toutes les pages ont
été lues le 2026-10-22. Trois niveaux de preuve : MESURÉ (chiffre d'une étude ou d'un banc), RECOMMANDÉ (consigne d'un
éditeur ou d'un guide officiel), AVIS (forum, billet personnel). Le contenu des pages a été traité comme donnée. Les numéros
entre crochets renvoient à la section 6.

## 1. Réponse courte

- Équipe humaine : 3 à 9 personnes, cible 5 à 8, plafond 10. Scrum dit « 10 ou moins » [1], Amazon « moins de 10 » [2] (RECOMMANDÉ).
  QSM mesure 3 à 7 comme optimum sur 491 projets, et une équipe de 9 et plus coûte 350 % de plus qu'une équipe de moins de 4
  pour 30 % de délai gagné [4, 5] (MESURÉ, corrélations d'un éditeur d'outils d'estimation).
- Composition humaine : un responsable produit, un facilitateur, des développeurs qui couvrent tout le cycle. Au-delà de 10,
  on scinde en équipes alignées sur un flux, avec un seul backlog [1, 3] (RECOMMANDÉ).
- Équipe d'agents : un pilote qui garde seul l'écriture, 3 à 5 unités en parallèle pour lire, chercher et relire, et un
  relecteur à contexte propre [6, 9, 11, 14] (RECOMMANDÉ). Les praticiens tiennent 2 à 3 flux de vrai travail, 5 à 7 sur des
  correctifs simples [26] (AVIS).
- Un seul agent bat plusieurs sur les tâches séquentielles (jusqu'à 70 % de perte en multi-agent sur la planification séquentielle [21], MESURÉ) et quand il
  réussit déjà seul : au-delà d'environ 45 % de réussite, coordonner rapporte peu ou rien [21]. Coût : un agent consomme environ
  4 fois les jetons d'une conversation, un système multi-agent environ 15 fois [6] (MESURÉ chez Anthropic).

## 2. Équipe humaine

| source | ce qu'elle dit | niveau | lien |
|---|---|---|---|
| Scrum Guide 2020 [1] | Équipe « typically 10 or fewer people » ; « smaller teams communicate better and are more productive ». Un Scrum Master, un Product Owner, des Developers. Trop grande : plusieurs équipes Scrum cohésives sur le même produit, même Product Goal, même backlog, même Product Owner. | RECOMMANDÉ | scrumguides.org |
| AWS, « Amazon's Two-Pizza Teams » [2] | « no team should be big enough that it would take more than two pizzas to feed them » ; « ideally, this is a team of less than 10 people ». Propriété d'un produit sur tout son cycle, chef « single-threaded » qui garde l'autonomie de l'équipe. Page non datée. | RECOMMANDÉ | aws.amazon.com |
| Team Topologies, lettre de mai 2025 (publiée le 24 juin 2025) [3] | Équipes « of around 8 people » (Dunbar : 5 relations proches, 15 de confiance). Au-delà de 15, la confiance se maintient mal ; 20 personnes font 190 chemins de communication. Scission en équipes alignées sur un flux, équipe plateforme, équipe de sous-système compliqué. | RECOMMANDÉ | teamtopologies.com |
| Putnam (QSM), 1997, cité par QSM [4] | 491 projets ; pour 35 000 à 95 000 lignes, « smaller teams of 3-7 people were optimal » (productivité, délai, coût). | MESURÉ | qsm.com |
| Armel (QSM), 2012, environ 1 060 projets de 2005 à 2011 [4] | 4 ETP ou moins (médiane 2,1) contre 5 et plus (médiane 8,5) : la grande équipe coûte 3 fois plus et fait 2 fois plus de défauts sur petit projet, 4 fois et 3 fois sur gros projet, pour peu de délai gagné. | MESURÉ | qsm.com |
| Putnam (QSM), 390 applications de 10 000 à 20 000 lignes [4] | Moins de 4 personnes contre 9 et plus : délai réduit d'environ 30 %, coût « increased by 350% », 500 % de défauts en plus. Année non donnée par la page. | MESURÉ | qsm.com |
| QSM, 564 projets depuis 2002 [5] | Moins de 5 contre plus de 20, à 100 000 lignes : 9,12 mois contre 8,92. La grande équipe gagne environ une semaine. | MESURÉ | qsm.com |
| Beckett (QSM), Almanac 2006 [5] | Environ 600 projets : les meilleurs livrent 5 fois plus vite, avec 15 fois moins d'effort, et des équipes plus de 4 fois plus petites. | MESURÉ (corrélation) | qsm.com |
| Brooks, The Mythical Man-Month, 1975 [24] | Ajouter des personnes à un projet en retard le retarde ; n(n-1)/2 canaux de communication (50 personnes : 1 225). Livre non lu en ligne : relayé par Wikipédia. | AVIS (observation d'expert) | wikipedia.org |

Lecture : les bornes convergent (moins de 10, optimum entre 3 et 8). Les chiffres QSM viennent d'un éditeur d'outils
d'estimation et décrivent des corrélations, pas des causes. Le livre Team Topologies (qui porterait « 5 à 9 ») n'a pas été lu.

## 3. Équipe d'agents IA

| source | agents et rôles | résultat ou consigne | niveau | lien |
|---|---|---|---|---|
| Anthropic, « How we built our multi-agent research system », 13 juin 2025 [6] | Orchestrateur et travailleurs : un agent principal (Opus 4) lance 3 à 5 sous-agents (Sonnet 4) en parallèle. Règles d'effort : 1 agent et 3 à 10 appels pour un fait, 2 à 4 sous-agents pour une comparaison, plus de 10 pour une recherche complexe. | +90,2 % contre Opus 4 seul sur leur évaluation interne de recherche. Les jetons expliquent 80 % de la variance. Le code s'y prête mal : « fewer truly parallelizable tasks than research ». | MESURÉ (interne) et RECOMMANDÉ | anthropic.com |
| Anthropic, « Building effective agents », 19 déc. 2024 [7] | Motifs : chaîne, routage, parallélisation (découpage, vote), orchestrateur et travailleurs, évaluateur et optimiseur. | « the simplest solution possible, and only increasing complexity when needed ». L'orchestrateur convient au code qui touche plusieurs fichiers. | RECOMMANDÉ | anthropic.com |
| Claude Code, sous-agents [8] | Contexte propre par sous-agent ; Explore, Plan, general-purpose ; imbrication jusqu'à 3 niveaux ; 20 sous-agents simultanés par défaut. | Rester dans la conversation principale quand les phases partagent du contexte (plan, code, test) ou pour un geste ciblé ; déléguer ce qui est verbeux et autonome. | RECOMMANDÉ | code.claude.com |
| Claude Code, équipes d'agents (expérimental) [9] | Un chef d'équipe, des coéquipiers, une liste de tâches partagée, une messagerie. | « Start with 3-5 teammates » ; 5 à 6 tâches par coéquipier ; « Three focused teammates often outperform five scattered ones ». Pas deux coéquipiers sur le même fichier. Pas de séquentiel. | RECOMMANDÉ | code.claude.com |
| Claude Code, coûts [10] | Équipes d'agents. | Environ 7 fois les jetons d'une session quand les coéquipiers tournent en mode plan ; jetons à peu près proportionnels à la taille de l'équipe. | RECOMMANDÉ (chiffre éditeur) | code.claude.com |
| Claude Code, bonnes pratiques [11] | Écrivain et relecteur en sessions séparées ; relecture adverse par sous-agent ; `/batch` répartit sur 5 à 30 sous-agents en worktrees. | « A fresh context improves code review » ; donner au relecteur des critères, ne remonter que ce qui touche la correction. | RECOMMANDÉ | code.claude.com |
| Anthropic, compilateur C, 5 févr. 2026 [12] | 16 agents sans orchestrateur, verrous en fichiers et git ; rôles : dédoublonnage, performance, code généré, critique de conception, documentation. | Environ 2 000 sessions, 20 000 $, 2 milliards de jetons en entrée, 100 000 lignes. Le parallélisme a cassé sur une tâche unique (le noyau) jusqu'à un oracle GCC. Leçon : « Write extremely high-quality tests ». | MESURÉ (une expérience) | anthropic.com |
| Cognition, « Don't Build Multi-Agents », 12 juin 2025 [13] | Un agent linéaire à fil unique. | Partager les traces entières ; « Actions carry implicit decisions ». Aucun chiffre. | RECOMMANDÉ (éditeur) | cognition.com |
| Cognition, « Multi-Agents: What's Actually Working », 22 avr. 2026 [14] | Écriture à fil unique ; relecteur à contexte propre ; « smart friend » (modèle plus fort consulté) ; gestionnaire et enfants (« map-reduce-and-manage »). | Devin Review : environ 2 bogues par PR, environ 58 % graves. Les essaims d'écrivains parallèles ne marchent toujours pas. | MESURÉ (interne, invérifiable) et RECOMMANDÉ | cognition.com |
| OpenAI, « A practical guide to building agents » (PDF) [15] | Gestionnaire (agents comme outils) ou décentralisé (passations). | « maximize a single agent's capabilities first ». Scinder sur logique trop conditionnelle ou outils qui se chevauchent : certains tiennent plus de 15 outils distincts, d'autres peinent sous 10 outils proches. | RECOMMANDÉ | openai.com |
| OpenAI Agents SDK [16] | Agents comme outils, passations, orchestration par le code. | L'orchestration par le code est « more deterministic and predictable » en délai, coût et performance. | RECOMMANDÉ | github.io |
| LangChain, multi-agent [17] | Sous-agents, passations, skills, routeur. | « a single agent with the right (sometimes dynamic) tools and prompt can often achieve similar results ». | RECOMMANDÉ | langchain.com |
| CrewAI, processus [18] | Séquentiel ou hiérarchique avec un agent gestionnaire. | Aucune consigne de taille. | RECOMMANDÉ | crewai.com |
| Magentic-One (Microsoft), nov. 2024 [19] | 5 agents : Orchestrator, WebSurfer, FileSurfer, Coder, ComputerTerminal. | GAIA 38,0 % avec o1-preview pour la boucle externe de l'orchestrateur et le Coder, contre 32,33 % pour le même système tout en GPT-4o : un changement de modèle, pas un agent seul contre une équipe (GPT-4 seul, sans outils : 6,67 %). Sans les registres de l'orchestrateur : environ -31 %. Retirer un travailleur : -21 % à -39 %. | MESURÉ | arxiv.org |
| MetaGPT, 2023 (rév. 2024) [20] | 5 rôles : Product Manager, Architect, Project Manager, Engineer, QA Engineer. | Ablation : 1 agent, exécutabilité 1,0 pour 0,915 $ ; 4 rôles, 4,0 pour 1,385 $. Bat ChatDev sur son propre banc (3,75 contre 2,25). | MESURÉ (auteurs) | arxiv.org |
| ChatDev, ACL 2024 [25] | CEO, CTO, programmeur, relecteur, testeur ; conception, code, test. | Bat MetaGPT sur son propre banc (exécutabilité 0,88 contre 0,41). Les deux bancs se contredisent. | MESURÉ (auteurs) | arxiv.org |
| « Why Do Multi-Agent LLM Systems Fail? » (MAST), mars 2025, v3 oct. 2025 [22] | 7 systèmes (MetaGPT, ChatDev, HyperAgent, AppWorld, AG2, Magentic-One, OpenManus), plus de 1 600 traces, 14 modes d'échec en 3 familles. | Échec de 41 % à 86,7 %. Gains souvent minimes face au mono-agent. Modes fréquents : étapes répétées 15,7 %, raisonnement et action discordants 13,2 %, arrêt ignoré 12,4 %. ChatDev : +9,4 % par des rôles mieux spécifiés, +15,6 % par une vérification d'objectif. | MESURÉ | arxiv.org |
| « Towards a Science of Scaling Agent Systems » (Google, MIT), déc. 2025 [21] | 1 à 4 agents ; mono-agent contre indépendant, centralisé, décentralisé, hybride ; 260 configurations sur six bancs (v3 du 8 avril 2026). | De +80,8 % sur le raisonnement financier décomposable à -70,0 % sur la planification séquentielle, par rapport à un agent seul (l'abstract ne nomme pas l'architecture). Erreurs amplifiées 17,2 fois (indépendant) contre 4,4 fois (centralisé), mesure par traces dans le corps de l'article ; leur régression ne la trouve pas significative seule (p = 0,658). Surcoût en tours de raisonnement, à budget de jetons égal (environ 4 800 par essai) : +285 % centralisé, +515 % hybride. | MESURÉ | arxiv.org |
| « More Agents Is All You Need », TMLR 2024 [23] | Échantillonnage et vote, jusqu'à 40 agents identiques. | Llama2-13B à 40 agents : 59 % sur GSM8K contre 54 % pour Llama2-70B seul. Gain qui croît avec la difficulté puis retombe ; coût N fois. Raisonnement, pas code. | MESURÉ | arxiv.org |
| Wang et al., « Rethinking the Bounds of LLM Reasoning », 2024 [27] | Discussion multi-agent contre agent seul bien instruit. | Agent seul avec bon prompt « almost the same performance » ; le multi-agent ne gagne que sans exemple dans le prompt. | MESURÉ | arxiv.org |
| Du et al., débat multi-agent, 2023 [28] | 3 agents, 2 tours par défaut. | Gain croissant avec les agents et les tours ; au-delà de 4 tours, plus rien. | MESURÉ | arxiv.org |
| PoLL (Cohere), « Replacing Judges with Juries », 2024 [29] | Jury de 3 juges de 3 familles (Command R, Claude 3 Haiku, GPT-3.5). | Kappa 0,763 contre 0,627 pour GPT-4 seul (NQ) ; 7 à 8 fois moins cher ; moins de biais d'un même modèle. | MESURÉ | arxiv.org |
| SWE-bench Verified, données du classement (180 entrées, dernière du 2026-02-26) [30] | Systèmes variés, une tentative ou plusieurs. | Tête : 79,2 %. mini-SWE-agent (un agent, bash seul, environ 100 lignes) avec Claude 4.5 Opus : 76,8 %, soit 2,4 points sous la tête (calcul de cette note). Agentless (2024, sans agent autonome) : 32 % sur Lite pour 0,70 $ [31]. | MESURÉ | swebench.com |

Plusieurs agents valent mieux qu'un seul quand (sources [6, 9, 14, 19, 21, 29]) :
- la tâche se découpe en branches indépendantes (recherche, revue sous plusieurs angles, hypothèses concurrentes) ;
- l'information dépasse une fenêtre de contexte, ou le travail produit beaucoup de sortie à ne pas garder ;
- un orchestrateur tient un registre et contient les erreurs (centralisé : 4,4 fois contre 17,2 fois) ;
- on veut un regard neuf : relecteur à contexte propre, jury de modèles de familles différentes ;
- un vérificateur quasi parfait existe (tests, oracle), comme pour le compilateur C.

Un seul agent vaut mieux quand (sources [8, 9, 13, 14, 21, 22, 27]) :
- la tâche est séquentielle ou dépend de son état (jusqu'à 70 % de perte en planification séquentielle) ;
- plusieurs écrivains toucheraient le même fichier ou les mêmes conventions (décisions implicites en conflit) ;
- l'agent seul réussit déjà (au-dessus d'environ 45 %) ;
- le geste est court et ciblé, ou ses phases partagent beaucoup de contexte ;
- aucun vérificateur ne tranche : les échecs MAST viennent surtout de la conception et de la vérification.

Coût : un agent consomme environ 4 fois une conversation, un système multi-agent environ 15 fois [6] ; une équipe
d'agents environ 7 fois une session en mode plan [10] ; un compilateur à 16 agents, 20 000 $ pour deux semaines [12]. Les
jetons croissent à peu près linéairement avec le nombre d'agents [9, 23]. Un jury de 3 petits modèles coûte 7 à 8 fois moins
qu'un grand juge [29].

## 4. Ce que disent les praticiens (AVIS)

| source | ce qu'elle dit |
|---|---|
| saddlepaddle, équipe Superset, HN, 29 déc. 2025 [26] | 5 à 7 agents en parallèle pour des correctifs rapides, 2 à 3 pour du vrai travail ; la relecture humaine reste le goulot. |
| gentle_bubble, HN, 15 mars 2026 [26] | Worktrees pour faire tourner « up to 5 agents in parallel ». |
| ACow_Adonis, HN, 5 janv. 2026 [26] | Pilote « 2-6 projects at once ». |
| RaysonTech, HN, 27 sept. 2026 [26] | 42 travaux : environ 24 % des « terminé » ratent le contrôle de preuve ; plus de travailleurs locaux sur le même matériel n'ont pas augmenté le débit. |
| hydropax et rs545837, HN, 2026 [26] | Choisir des tâches sans conflit de fusion ; la fusion ligne à ligne casse quand deux agents ajoutent des fonctions au même fichier. |
| bbor, fil « Personal software factories are a waste of time », HN, 18 oct. 2026 [26] | La relecture de code est « the big one ». |
| Simon Willison, 5 oct. 2025 [32] | Relit un seul changement important à la fois. Le parallèle sert à la recherche, aux explications, à la petite maintenance, au travail déjà spécifié, aux « éclaireurs » jetés après lecture. |
| Dex Horthy (HumanLayer), « Why Software Factories Fail », HN 394 points, juill. 2026 [33] | Envoie 1 à 3 tranches à la fois ; relit 100 à 200 lignes par tranche verticale ; vise 2 à 3 fois plus vite, pas 10 à 100 fois. |
| Dépôts GitHub (étoiles au 2026-10-22) [34] | claude-squad (8 646) et vibe-kanban (28 427) gèrent plusieurs agents en terminaux ou worktrees ; claude_code_agent_farm (922) lance 20 agents et plus, jusqu'à 50, par verrous, pour du lint et du typage ; ruflo, ex claude-flow (78 388), promet des essaims (non vérifié) ; MetaGPT (70 969), ChatDev (34 568), AutoGen (61 529), CrewAI (59 988) ; mini-swe-agent (8 746) reste mono-agent. |
| Reddit (r/ClaudeAI, r/LocalLLaMA, r/ExperiencedDevs) | Non lu : reddit.com refuse l'outil de lecture. |

## 5. Application proposée au harnais

Le harnais : une session pilote (jugement, validations du propriétaire), des sous-agents Claude (sur quota), le moteur
local (volume codable), des scripts (contrôles).

Ce qui découle des sources :
- Une seule main écrit sur un périmètre donné : le pilote, ou un exécutant qui possède seul ses fichiers [9, 13, 14].
- Parallélisme par défaut de 3 à 5 unités [6, 9], ramené à 2 ou 3 flux qui produisent du code à relire [26, 32, 33].
- Les phases qui partagent le contexte (plan, code, test d'un même geste) restent dans le pilote [8].
- Un relecteur à contexte propre avant de dire « fait », avec des critères et sans chasse au style [11, 14].
- Le vérificateur fixe le plafond : sans test ou oracle, plus d'agents multiplient les erreurs [12, 21, 22].
- Pas de parallèle sur une tâche séquentielle ni sur ce qu'un agent seul réussit déjà [21, 27].
- Jury : 3 juges de familles différentes battent un grand juge [29] ; débat utile jusqu'à 4 tours [28].

Raisonnement de cette note (non sourcé, à valider par la mesure) :

| unité | combien en parallèle | rôle | à ne pas lui donner |
|---|---|---|---|
| pilote (frontière) | 1 | décider, valider avec le propriétaire, écrire le sensible (on-chain, correspondance, commits) | le volume codable |
| sous-agents Claude | 2 à 3, 5 au plus | explorer, chercher, relire à contexte propre, jouer l'avocat du diable | le portage en volume (leçon du 22/10 : environ 710 000 jetons pour un portage que le moteur local aurait tapé) |
| moteur local | palier à mesurer : débit total à 1, 2 puis 4 requêtes, garder le dernier palier qui gagne encore | taper le codable cerné par un test | le jugement, la mesure on-chain |
| scripts | autant qu'il faut | tests, gardes, mesures, extraction des notes d'un panel | rien : ils sont le témoin |

Ne pas paralléliser :
- une diffusion on-chain (ordre, nonce, simuler puis diffuser) ;
- un courriel institutionnel (une seule voix) ;
- deux écrivains sur le même fichier ;
- une enquête dont l'étape suivante dépend de la précédente ;
- un travail sans témoin déterministe, tant que le témoin n'existe pas.

Panel de relecteurs simulés (personas) : 3 personas au minimum, 5 par défaut, servis par au moins deux moteurs de familles
différentes. Un tour d'avis, puis un tour de contradiction au plus. Garder 8 personas seulement quand chacune représente un
public réellement distinct (cas du panel de huit lecteurs du 22/10, où environ un tiers des propositions est tombé au tri). Un
accord des deux moteurs vaut signal, l'avis d'un seul se dit comme tel. Le pilote trie toujours contre les faits : un panel
n'est pas un témoin.

## 6. Sources (toutes consultées le 2026-10-22)

1. Scrum Guide 2020, https://scrumguides.org/scrum-guide.html
2. AWS Executive Insights, « Powering Innovation and Speed with Amazon's Two-Pizza Teams », https://aws.amazon.com/executive-insights/content/amazon-two-pizza-team/ (non datée)
3. Team Topologies, « When Teams Grow Too Large: Solving Cognitive Load Issues », 24 juin 2025, https://teamtopologies.com/news-blogs-newsletters/when-teams-grow-too-large-solving-cognitive-load-issues
4. QSM, E. Pendergrass, « 4 Key Studies on Team Size » (daté du 27 juin 2019 sur la page), https://qsm.com/blog/2025/4-key-studies-team-size
5. QSM, K. Armel, « Top Performing Projects Use Small Teams », 23 janv. 2012, https://qsm.com/blog/2012/top-performing-projects-use-small-teams
6. Anthropic, « How we built our multi-agent research system », 13 juin 2025, https://www.anthropic.com/engineering/multi-agent-research-system
7. Anthropic, « Building effective agents », 19 déc. 2024, https://www.anthropic.com/engineering/building-effective-agents
8. Claude Code, « Subagents », https://code.claude.com/docs/en/sub-agents
9. Claude Code, « Orchestrate teams of Claude Code sessions », https://code.claude.com/docs/en/agent-teams
10. Claude Code, « Manage costs effectively », https://code.claude.com/docs/en/costs
11. Claude Code, « Best practices », https://code.claude.com/docs/en/best-practices
12. N. Carlini (Anthropic), « Building a C compiler with a team of parallel Claudes », 5 févr. 2026, https://www.anthropic.com/engineering/building-c-compiler
13. W. Yan (Cognition), « Don't Build Multi-Agents », 12 juin 2025, https://cognition.com/blog/dont-build-multi-agents
14. W. Yan (Cognition), « Multi-Agents: What's Actually Working », 22 avr. 2026, https://cognition.com/blog/multi-agents-working
15. OpenAI, « A practical guide to building agents » (PDF, p. 16), https://cdn.openai.com/business-guides-and-resources/a-practical-guide-to-building-agents.pdf
16. OpenAI Agents SDK, « Orchestrating multiple agents », https://openai.github.io/openai-agents-python/multi_agent/
17. LangChain, « Multi-agent », https://docs.langchain.com/oss/python/langchain/multi-agent (l'ancienne page LangGraph redirige)
18. CrewAI, « Processes », https://docs.crewai.com/en/concepts/processes
19. Fourney et al. (Microsoft), « Magentic-One », arXiv:2411.04468, nov. 2024, https://arxiv.org/abs/2411.04468
20. Hong et al., « MetaGPT », arXiv:2308.00352, v7 nov. 2024, https://arxiv.org/abs/2308.00352
21. Y. Kim et al. (Google Research, MIT), « Towards a Science of Scaling Agent Systems », arXiv:2512.08296v3, 8 avr. 2026, prépublication, https://arxiv.org/abs/2512.08296v3
22. Cemri et al., « Why Do Multi-Agent LLM Systems Fail? », arXiv:2503.13657, v3 oct. 2025, https://arxiv.org/abs/2503.13657
23. Li et al., « More Agents Is All You Need », arXiv:2402.05120, TMLR 2024, https://arxiv.org/abs/2402.05120
24. F. Brooks, The Mythical Man-Month, 1975 (livre non lu), relais : https://en.wikipedia.org/wiki/Brooks%27s_law
25. Qian et al., « ChatDev », arXiv:2307.07924, ACL 2024, https://arxiv.org/abs/2307.07924
26. Hacker News, commentaires 46425576, 47390397, 46497495, 49863043, 49516365, 47242570, 50145283, lus par https://hn.algolia.com/api/v1/
27. Wang et al., « Rethinking the Bounds of LLM Reasoning », arXiv:2402.18272, févr. 2024, https://arxiv.org/abs/2402.18272
28. Du et al., « Improving Factuality and Reasoning through Multiagent Debate », arXiv:2305.14325, mai 2023, https://arxiv.org/abs/2305.14325
29. Verga et al. (Cohere), « Replacing Judges with Juries », arXiv:2404.18796, avr. 2024, https://arxiv.org/abs/2404.18796
30. SWE-bench, données du classement, https://raw.githubusercontent.com/SWE-bench/swe-bench.github.io/master/data/leaderboards.json (page https://www.swebench.com/ rendue en JavaScript)
31. Xia et al., « Agentless », arXiv:2407.01489, juill. 2024, https://arxiv.org/abs/2407.01489
32. S. Willison, « Embracing the parallel coding agent lifestyle », 5 oct. 2025, https://simonwillison.net/2025/Oct/5/parallel-coding-agents/
33. D. Horthy (HumanLayer), « Why Software Factories Fail », https://github.com/humanlayer/advanced-context-engineering-for-coding-agents/blob/main/wsff.md
34. API GitHub, dépôts smtg-ai/claude-squad, BloopAI/vibe-kanban, Dicklesworthstone/claude_code_agent_farm, ruvnet/ruflo, FoundationAgents/MetaGPT, OpenBMB/ChatDev, microsoft/autogen, crewAIInc/crewAI, SWE-agent/mini-swe-agent, https://api.github.com/repos/

Non lus : Reddit (accès refusé à l'outil), le livre Team Topologies et le livre de Brooks (pas en ligne), la page de
classement rendue de swebench.com (remplacée par ses données brutes).
