# Memoire portable

Un agent sans memoire reapprend a chaque session. La memoire du harnais est un magasin de faits que
les deux runtimes (frontiere et local) lisent, pour qu'une lecon apprise une fois serve partout. Ce
document dit sa forme et la discipline d'ecriture qui la rend portable.

## Un magasin, deux lecteurs

Le magasin est une source unique de verite : un fichier par fait, en Markdown, avec un frontmatter
(nom, description, type). Les deux runtimes le lisent par le meme mecanisme : un rappel par
DESCRIPTION, en lecture seule. Le modele de frontiere et le modele local voient la meme memoire.

La lecture seule est un choix de surete : le rappel sert le contexte, il ne laisse pas un modele
reecrire la memoire sans passer par la discipline d'ecriture ci-dessous.

## Un fichier, un fait

- **Un fait par fichier.** Un fichier qui porte deux faits se rappelle a moitie : la description ne
  peut pointer que l'un.
- **La description est le pointeur.** C'est elle, pas le corps, qui decide quand le fait est rappele.
  Mets le declencheur en tete, un declencheur par cas distinct. Une description vague est un fait
  perdu.
- **Un index leger.** Une ligne par fait, le nom du fichier porte le sens. L'index est charge a
  chaque session ; garde-le sous un plafond.
- **Types.** Qui est l'utilisateur, comment il travaille (retours), le projet en cours, les
  pointeurs externes. Un type par fait oriente le rappel.

## Portabilite : ecrire au plancher d'un petit modele

Le travail de portabilite n'est pas le format, c'est la LISIBILITE par un modele plus petit. Un fait
ecrit pour un modele de frontiere peut supposer un contexte qu'un modele local de taille moyenne n'a
pas. Ecris donc au plancher du plus petit modele qui lira la memoire :

- **Auto-portant.** Le fait se comprend seul, sans la session qui l'a ecrit.
- **Nomme la cible.** Le fichier, le drapeau, la commande, l'adresse exacte, pas "le script habituel".
- **Convertis le relatif.** "La semaine prochaine" devient une date ; "le nouveau serveur" devient
  son nom.
- **Lie les faits** par un pointeur `[[nom-du-fait]]`. Un lien vers un fait pas encore ecrit est une
  intention, pas une erreur.

## Aucun secret dans la memoire

Le magasin est recopie entre machines et survit a tout nettoyage de depot. Donc : **aucune valeur
secrete dans un fait.** Un fait NOMME la variable et le fichier qui portent un secret
(`<VAR_SECRET>`, `<FICHIER_ENV>`), jamais sa valeur. Cette regle est non negociable : une memoire est
le dernier endroit ou un secret devrait fuir, parce qu'elle voyage et persiste.

## Ce qui merite une memoire, et ce qui n'en merite pas

Ecris ce que le depot ne dit pas deja : une convention non ecrite, la raison d'un choix, un piege
qu'aucune config n'avoue, un retour de l'utilisateur sur la maniere de travailler. N'ecris pas ce que
le code, l'historique git ou un fichier de config portent deja : ce serait un cache qui se perime.
Avant d'ecrire, cherche le fichier qui couvre deja le sujet et mets-le a jour plutot que d'en creer un
double ; supprime un fait que l'etat mesure contredit.

## Coutures a customiser (emplacements)

- Le chemin du magasin et son index.
- Le mecanisme de rappel par description propre aux runtimes retenus.
- Le plafond de taille de l'index.
- La passe de synchronisation entre machines (qui ne doit jamais ecraser un fait plus recent, ni
  porter de secret).

## Temoin

La memoire est portable quand un modele local de taille moyenne, lisant un fait seul, agit
correctement dessus sans la session d'origine. Le test : prends un fait au hasard, donne-le au petit
modele hors contexte, et verifie qu'il nomme la bonne cible. S'il doit deviner, le fait n'est pas
portable.

Liens : [architecture-4-plans.md](architecture-4-plans.md),
[workspace-routing-orchestration.md](workspace-routing-orchestration.md).
