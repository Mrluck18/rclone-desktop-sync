# rclone-desktop-sync

Sincronizzazione bidirezionale automatica della cartella **Scrivania** (`Desktop`) tra più computer Linux tramite **Google Drive**, **rclone** (`bisync`) e **systemd**.

Compatibile con **Debian** (e derivate), **Fedora** e **Arch Linux**.

## Requisiti

- rclone **>= 1.58** (prima versione con `bisync`). Se il pacchetto della tua distribuzione è più vecchio, installa quello ufficiale da <https://rclone.org/install/>.
- `xdg-user-dirs`, systemd con sessione utente.

## Caratteristiche

- Rilevamento automatico della Scrivania (`xdg-user-dir DESKTOP`), indipendente dalla lingua di sistema.
- Guardia anti-sovrapposizione con `flock` e controllo DNS (`getent`) prima di ogni ciclo. Il controllo verifica la risoluzione del nome, non la raggiungibilità effettiva.
- Esclusioni tramite `~/.rclone-filters`.

## 1. Credenziali Google Cloud (consigliato)

Per evitare l'errore `403 rateLimitExceeded` dovuto alle quote condivise di rclone:

1. Crea un progetto su [Google Cloud Console](https://console.cloud.google.com/).
2. Abilita **Google Drive API** da **API e servizi > Libreria**.
3. Configura **Google Auth Platform** (tipo **Esterno**) e aggiungi il tuo indirizzo Gmail in **Pubblico > Utenti di test**.
4. Crea un client OAuth di tipo **Applicazione desktop** in **Client** e annota **Client ID** e **Client Secret**.

## 2. Installazione

```bash
git clone [https://github.com/](https://github.com/)mrlucks18/rclone-desktop-sync.git
cd rclone-desktop-sync
./install.sh
```

## 3. Configurazione rclone e primo allineamento

1. Sul primo PC esegui `rclone config`, crea un remote chiamato `gdrive` (tipo `drive`, scope 1), inserisci `client_id` e `client_secret` e completa il login nel browser.
2. Copia `~/.config/rclone/rclone.conf` sul secondo PC per non ripetere l'autenticazione.
3. Esegui il primo allineamento su ciascun computer, **uno alla volta**:

```bash
rclone bisync "$(xdg-user-dir DESKTOP)" gdrive:Scrivania \
  --filters-file ~/.rclone-filters \
  --resync --tpslimit 8 --verbose
```

## 4. Risoluzione problemi

Sincronizzazione attiva anche prima del login grafico:

```bash
loginctl enable-linger "$USER"
```

Errore `chtimes: operation not permitted`: verifica che i file della Scrivania appartengano al tuo utente:

```bash
sudo chown -R "$USER:$USER" "$(xdg-user-dir DESKTOP)"
```

Bisync fallisce ripetutamente (stato incoerente o lock residuo): controlla il log e, se necessario, ripeti il comando `--resync` del punto 3.

Log in tempo reale:

```bash
tail -f ~/.rclone_sync.log
```
