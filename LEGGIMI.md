# PavoBar

[English guide](README.md) · [Scarica i sorgenti della 1.3](https://github.com/eventorizon/pavobar/archive/refs/tags/v1.3.0.zip) · [Segnala un problema](https://github.com/eventorizon/pavobar/issues)

![Il pavone e un esempio del menu con sei icone raccolte](Media/pavobar-menu.jpg)

Quando la fotocamera del MacBook o il menu dell’app in primo piano lasciano poco spazio, apri il pavone vicino all’orologio. Porta il puntatore sul nome di un’app per trovare i comandi che rende disponibili tramite Accessibilità.

**Versione 1.3, build 7.** PavoBar vive nella barra dei menu. L’interfaccia è in italiano. Nell’illustrazione abbiamo usato nomi di esempio.

## Compilazione e primo avvio

Pubblichiamo i **sorgenti**. L’app è universale per Apple Silicon e Intel, con macOS 13 come versione minima di destinazione. Le versioni precedenti sono state provate su due Mac Apple Silicon con macOS 15. Restano da verificare i Mac Intel e macOS 13 e 14.

1. Installa Xcode con il relativo SDK per macOS e aprilo una volta per completare la configurazione. Abbiamo verificato Xcode 26.3 con Swift 6.2.4.
2. Estrai lo [ZIP dei sorgenti](https://github.com/eventorizon/pavobar/archive/refs/tags/v1.3.0.zip). Nel Terminale scrivi `cd` seguito da uno spazio, trascina la cartella estratta nella finestra e premi Invio.
3. Controlla [install.sh](install.sh) e [compila.sh](compila.sh), poi esegui

```sh
bash install.sh && open "$HOME/Applications/PavoBar.app"
```

Il comando compila sul Mac, applica una firma locale ad hoc e ne controlla la validità. Si ferma se trova già un’app con lo stesso percorso. Funziona senza sudo. Questa edizione non comprende un pacchetto notarizzato.

Se Swift non riesce a caricare AppKit, controlla `xcrun swiftc --version` e l’SDK di macOS. Se `DEVELOPER_DIR` è vuota, lo script preferisce Xcode nella cartella Applicazioni. Puoi scegliere un percorso per la singola compilazione.

```sh
DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer" bash install.sh
```

## Dove sono finite le mie icone?

- Se manca il permesso, al primo avvio PavoBar chiede a macOS di mostrare la richiesta di Accessibilità. Puoi rimandare. Il pavone ricorda di avertelo chiesto per questa build. Per riprovare scegli **Abilita i menu… → Richiedi accesso**. Se il pannello non appare, scegli **Apri Impostazioni**. Il percorso è **Impostazioni di Sistema → Privacy e sicurezza → Accessibilità**. È un permesso ampio. Concedilo solo dopo aver verificato il codice. Se manca la voce, premi **+**, poi **⇧⌘G** e scrivi `~/Applications/PavoBar.app`. Riapri il menu del pavone. Senza consenso puoi già consultare un elenco ridotto.
- **Icone raccolte** elenca le voci fuori barra. Passa sul nome per vedere i comandi disponibili. Alcune app espongono solo un pannello personalizzato. Quando è possibile puoi aprire la relativa finestra, per esempio con **Apri la finestra di Tailscale**.
- Nel sottomenu di un’app scegli **Mantieni nella barra**. PavoBar espande per un attimo la barra e simula un trascinamento con ⌘. Lascia fermo il puntatore durante lo spostamento. L’icona originale continua a mostrare il suo stato, per esempio la sincronizzazione di Dropbox. Per annullare scegli **Visibili nella barra → nome dell’app → Raccogli nel pavone**.
- Alcune icone sono bloccate o hanno troppo poco spazio. Per provare a mano, disattiva **Barra compatta** e trascinala a destra della linea tenendo premuto **⌘**. Lascia la linea a sinistra del pavone e riattiva la modalità compatta.
- **Cerca nelle icone…** apre la griglia. Scrivi il nome, usa le frecce e premi Invio. **Esc** chiude la griglia. Se perdi di vista il pavone, richiama PavoBar da Spotlight.
- **Apri al login** è facoltativo. Se macOS rimanda alla finestra **Elementi login**, aggiungi l’app una sola volta. **Esci da PavoBar** restituisce lo spazio alla barra dei menu.

![La griglia AppKit di PavoBar con dodici elementi di esempio](Media/pavobar-grid.png)

## Come funziona

PavoBar legge i metadati delle finestre di stato, tiene conto della fotocamera e della posizione degli schermi, costruisce il menu quando lo apri e ricontrolla il destinatario prima di attivare un comando. Dopo la chiusura svuota il menu. Non registra lo schermo, non cattura periodicamente immagini e non invia telemetria. Funziona senza account.

Dal Terminale di un Mac con sessione grafica attiva puoi eseguire `bash Prove/verifica.sh`. Le prove coprono i comandi, le disposizioni della griglia, il notch, più schermi, 71 icone di esempio e un controllo in lettura delle icone locali. I casi di apertura al login sono simulati. [Prove e limiti in inglese](TESTING.md)

## Aggiornamenti e rimozione

La versione compilata con le impostazioni predefinite si aggiorna manualmente. Il [supporto facoltativo a Sparkle](Aggiornamenti/README.md) è destinato alle distribuzioni firmate. Il canale pubblico per gli aggiornamenti automatici è ancora inattivo.

Per aggiornare, esci dall’app e conserva la versione precedente fuori da Applicazioni. Compila la nuova nello stesso percorso. macOS può richiedere nuovamente il permesso. Verifica che ci sia una sola voce di login. Per disinstallare, disattiva l’avvio al login, esci, rimuovi l’app e revoca il permesso in Accessibilità. L’identificativo `it.lucademarini.ventaglio` conserva il nome storico del progetto.

Se il pavone ti ha aiutato a ritrovare un’icona, qui puoi offrirmi un caffè.

[![Buy me a coffee?](Media/coffee.svg)](https://buymeacoffee.com/lucadarkmah)

## Crediti e licenza

Un progetto di [Luca De Marini](https://www.lucademarini.com/thedarkmaster/). Ringraziamo Corey Haines per [Coat Check](https://github.com/coreyhaines31/coatcheck) e Nicholas Glazkov per [Overhang](https://github.com/nicglazkov/overhang). I [crediti e le licenze originali](Crediti/) sono inclusi anche nell’app.

Il codice è distribuito con [licenza MIT](LICENSE). Il nome e il logo PavoBar restano di Luca De Marini. La licenza non concede diritti sul marchio. Puoi riprodurre la grafica originale per distribuire una copia integra o parlare di PavoBar. Per le distribuzioni modificate ti chiediamo di scegliere un altro nome e una grafica propria.
