# Modalità notte per Noctalia

Plugin per **Noctalia v5** (sviluppato con v5.4.1), basato sull'esempio ufficiale Luau. Non è un plugin QML per Noctalia Shell v4.

- Temperatura da 1500 a 6400 K, applicata con un pulsante per evitare scritture continue durante il trascinamento.
- Accensione e spegnimento manuali persistenti; “Riprendi routine” riattiva la programmazione.
- Routine personalizzata con inizio/fine HH:MM, anche attraverso mezzanotte, oppure dal tramonto all'alba.
- Widget nella barra, scorciatoia nel centro di controllo e pannello dedicato.
- Impostazioni salvate dal servizio nativo e condivise con i controlli luce notturna già presenti in Noctalia.

## Requisiti

- Noctalia v5 con API plugin 26 o successiva (verificato su v5.4.1).
- Sessione Wayland e compositor con supporto alla correzione gamma.
- Git per scaricare il progetto; Python 3 e Luau servono solo per i test.

## Installazione

Scarica il repository e mantienilo nella directory scelta: il collegamento locale punta a questi file.

```sh
git clone https://github.com/mttbrbr/noctalia-plugin-night-mode.git
cd noctalia-plugin-night-mode
```

Con Noctalia in esecuzione, dalla directory del progetto:

```sh
mkdir -p ~/.local/share/noctalia/plugins
ln -s "$PWD" ~/.local/share/noctalia/plugins/night-mode
noctalia msg plugins enable mttbrbr/night-mode
```

In **Impostazioni → Centro di controllo → Scorciatoie**, aggiungi `mttbrbr/night-mode:night`. Clic: accendi/spegni; clic destro: pannello. Il pulsante evidenziato indica che il servizio è abilitato, anche durante la parte diurna della routine.

In **Impostazioni → Barra**, aggiungi il widget `mttbrbr/night-mode:widget`. Clic: pannello; clic destro: accendi/spegni. Il valore mostra la temperatura notturna configurata, non quella istantanea durante la transizione.

Il pannello può essere aperto anche senza widget:

```sh
noctalia msg panel-toggle mttbrbr/night-mode:panel
```

Per una scorciatoia del compositor, se il widget è caricato:

```sh
noctalia msg plugin mttbrbr/night-mode:widget all toggle
```

## Aggiornamento e rimozione

Per aggiornare, esegui `git pull --ff-only` nella directory del progetto, poi disabilita e riabilita il plugin dalle impostazioni di Noctalia.

Per rimuoverlo, spegni prima il filtro dal pannello, rimuovi widget e scorciatoia dalle impostazioni, quindi:

```sh
noctalia msg plugins disable mttbrbr/night-mode
rm ~/.local/share/noctalia/plugins/night-mode
```

Il comando `rm` rimuove soltanto il collegamento creato durante l'installazione.

## Routine e monitor

Per il tramonto configura prima la posizione nelle impostazioni Noctalia: coordinate manuali, indirizzo oppure localizzazione automatica. Senza una posizione valida la routine solare non può funzionare. Il plugin non abilita automaticamente la localizzazione via IP.

Gli orari sono quelli **globali** di Noctalia (`location.sunset`, `location.sunrise`, `location.custom_schedule`): cambiano anche il calendario del tema automatico. Le transizioni native durano un'ora centrata su alba/tramonto o sugli orari scelti. Le azioni manuali sono immediate e restano attive fino a “Riprendi routine”. Applicare una temperatura imposta anche la temperatura diurna neutra a 6500 K.

La correzione è delegata al servizio Night Light nativo, su tutte le uscite che supportano `wlr-gamma-control`. Non servono processi wlsunset/hyprsunset; altri gestori gamma attivi possono entrare in conflitto. Il supporto effettivo dipende dal compositor e dai driver: non è garantito su ogni schermo/HDR. Il plugin non simula il filtro con un overlay.

Disabilitare il plugin rimuove i suoi controlli ma lascia le impostazioni del servizio nativo: per rimuovere anche il filtro spegnilo prima dal pannello o esegui `noctalia msg nightlight-disable` e imposta `nightlight.force` a `false`.

## Verifica

```sh
noctalia plugins lint .
luau-compile control.luau panel.luau shortcut.luau widget.luau
python3 tests/run.py /percorso/a/luau
```

I test con API simulate esercitano accensione/spegnimento, errori IPC, validazione degli orari, routine attraverso mezzanotte, selezione solare e temperatura. La verifica visiva e del collegamento di più monitor richiede una sessione Noctalia attiva.

Riferimenti: [esempio ufficiale](https://github.com/noctalia-dev/official-plugins/tree/main/example), [Night Light](https://docs.noctalia.dev/noctalia/services/night-light/), [Location](https://docs.noctalia.dev/noctalia/services/location/), [installazione plugin](https://docs.noctalia.dev/noctalia/plugins/).
