Ce script PowerShell est un lanceur de jeux MS-DOS personnalisé (frontend graphique) pour DOSBox / D-Fend Reloaded.
Il permet de centraliser, parcourir et lancer des jeux rétro sous différents formats sans passer par la ligne de commande, le tout dans une interface graphique Windows Forms au thème sombre (Dark / Violet néon).

1. Architecture et Initialisation

• Journalisation (Write-LauncherLog) : Crée un dossier temporaire C:\DOS_TMP et enregistre chaque démarrage, erreur ou lancement dans le fichier dfend_launcher.log.
• Détection portable : Recherche automatiquement DOSBox.exe et le dossier Confs dans le répertoire courant ou parent, ainsi que 7zz.exe / 7z.exe pour accélérer l'extraction des archives en multithread.
• Génération graphique : Dessine dynamiquement en vectoriel (via System.Drawing) une icône Smiley Acid / Rave jaune néon utilisée comme icône de fenêtre et logo central.

2. Gestion du Catalogue de Jeux

Le script scanne automatiquement plusieurs emplacements (ROMs, VirtualHD, Games, Confs) et regroupe 3 types de sources dans une liste unifiée :
1. Profils D-Fend (.prof) : Lit les fichiers de configuration existants (nom, genre, année, lecteur CD/ISO monté, cycles CPU, exécutable cible).
2. Archives (.zip / .7z) : Détecte les jeux compressés et extrait l'année si elle est entre parenthèses dans le nom du fichier.
3. Dossiers décompressés : Repère les sous-dossiers contenant directement des exécutables DOS.

3. Sélection Intelligente et Lancement Universel

C'est le cœur technique du script, conçu pour éviter les blocages fréquents sous DOSBox :
• Filtrage des exécutables (Get-BestDosExecutable) : Ignore les utilitaires classiques (setup.exe, install.exe, setsound.exe, dos4gw.exe, crack.exe, etc.) et privilégie les fichiers .bat, puis .com, puis .exe situés à la racine du jeu.
• Conversion en noms courts DOS 8.3 (Get-DosShortPath) : Utilise l'objet COM Scripting.FileSystemObject pour récupérer le vrai chemin court Windows (ex. AIRBAL~1.EXE) sans jamais renommer ni copier le fichier original. Cela garantit le fonctionnement des jeux protégés qui vérifient leur propre nom au démarrage.
• Configuration à la volée (Invoke-DosBoxUniversal) : Génère un fichier C:\DOS_TMP\run.conf en plein écran (svga_s3, 32 Mo de RAM), monte automatiquement le lecteur C: (et D: si une image ISO/CD est configurée), navigue dans le bon sous-dossier et lance le jeu.

4. Fonctionnalités de l'Interface Graphique

• Recherche instantanée : Filtre la liste des jeux en temps réel lors de la saisie.
• Gestionnaire de jaquettes et captures : Indexe les images présentes dans Images, Covers, Boxart, Screenshots ou Capture en nettoyant les caractères spéciaux pour associer les visuels aux titres. Permet de faire défiler plusieurs images (< / >) ou d'en importer de nouvelles en cliquant sur l'aperçu.
• Contrôles de lancement :
	• JOUER (ou double-clic) : Extrait l'archive si nécessaire et lance automatiquement le meilleur exécutable détecté.
	• CHOISIR .EXE (ou clic droit) : Ouvre une fenêtre listant tous les .exe, .com et .bat du jeu pour lancer manuellement un fichier spécifique (utile pour accéder au SETUP.EXE afin de configurer la carte son).
	• LOGS : Ouvre une visionneuse intégrée pour consulter ou vider le journal d'activité.
