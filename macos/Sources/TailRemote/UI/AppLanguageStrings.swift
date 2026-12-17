import Foundation

extension AppLanguage {
    // Newline-delimited UTF-8 localization tables (one key list and one value block per language).
    static let strings: [String: [String: String]] = {
        let keys = rawKeys.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        var result: [String: [String: String]] = [:]
        result.reserveCapacity(rawTables.count)
        for (code, block) in rawTables {
            let values = block.split(separator: "\n", omittingEmptySubsequences: false)
            var table: [String: String] = [:]
            table.reserveCapacity(keys.count + (code == "en" ? englishOnlyStrings.count : 0))
            for (key, value) in zip(keys, values) {
                table[key] = String(value)
            }
            if code == "en" {
                for (key, value) in englishOnlyStrings {
                    table[key] = value
                }
            }
            result[code] = table
        }
        return result
    }()

    // English-only technical/backend errors (AppLanguage.t falls back to "en" automatically).
    private static let englishOnlyStrings: [String: String] = [
        "direct.noInterface": "No active IPv4 interface",
        "update.checkFailedTitle": "Update check failed",
        "alert.openFailed": "Could not open {name}",
        "ai.directFailed": "Direct network couldn’t start on this port.",
        "ai.updateFailed": "Couldn’t complete the update.",
    ]

    private static let rawKeys = """
    menu.local
    menu.connected
    menu.open
    menu.checkUpdates
    menu.updateAvailable
    menu.quit
    status.connected
    status.ready
    status.setupNeeded
    status.offline
    perm.title
    perm.screenName
    perm.screenDesc
    perm.accessibilityName
    perm.accessibilityDesc
    perm.grant
    perm.granted
    share.title
    share.copied
    share.copyLink
    direct.title
    direct.active
    direct.inactive
    direct.rotateHelp
    direct.portTooltip
    direct.portTitle
    direct.portApply
    direct.portHint
    direct.portInvalid
    footer.remoteUnlock
    footer.remoteUnlockHelp
    footer.launchAtLogin
    update.downloading
    update.verifying
    update.installing
    update.upToDateTitle
    update.upToDateBody
    update.ok
    ai.copy
    ai.copied
    share.openDirect
    """

    private static let rawTables: [(String, String)] = [
        ("en", """
        TailRemote · Local
        TailRemote · {count} connected
        Open TailRemote…
        Check for Updates…
        Update Available (v{version})…
        Quit TailRemote
        {count} connected
        Ready
        Setup needed
        Offline
        macOS permissions needed
        Screen Recording
        View this Mac’s screen
        Accessibility
        Control mouse and keyboard
        Grant
        Granted
        Share This Mac
        Copied
        Copy Link
        Direct Network
        All interfaces active · choose an address to share
        Also allow Wi-Fi, EasyTier, NetBird, or WireGuard
        Reset access token and sign out existing browsers
        Click to change port
        Direct Network Port
        Apply
        1024-65535 (excluding 17581)
        Enter a port between 1024 and 65535 (not 17581).
        Remote unlock
        Allow typing your password remotely on the macOS Lock Screen
        Launch at login
        Downloading v{version}… {pct}%
        Verifying update…
        Installing & restarting…
        You’re up to date
        TailRemote {version} is currently the newest version available.
        OK
        Copy for AI
        Copied · Paste to AI
        Open Direct Network
        """),
        ("zh-Hans", """
        TailRemote · 仅本地
        TailRemote · {count} 个已连接
        打开 TailRemote…
        检查更新…
        发现新版本 (v{version})…
        退出 TailRemote
        {count} 个已连接
        就绪
        待授权
        离线
        需要 macOS 权限
        屏幕录制
        查看此 Mac 的屏幕画面
        辅助功能
        远程控制鼠标与键盘
        去授权
        已授权
        共享此 Mac
        已复制
        复制链接
        直连网络
        所有网卡已启用 · 选择要分享的地址
        同时支持 Wi-Fi、EasyTier、NetBird 或 WireGuard
        重置访问令牌并注销已登录的浏览器
        点击修改端口
        直连网络端口
        应用
        1024-65535（不含 17581）
        请输入 1024 至 65535 之间的端口（不能为 17581）。
        远程解锁
        允许在 macOS 锁屏界面远程输入密码
        开机自启
        正在下载 v{version}… {pct}%
        正在校验安装包…
        正在安装并重启…
        已是最新版本
        TailRemote {version} 已是当前最新版本。
        好
        复制给 AI 排错
        已复制 · 粘贴给 AI
        打开直连网络
        """),
        ("zh-Hant", """
        TailRemote · 僅本機
        TailRemote · {count} 個已連線
        開啟 TailRemote…
        檢查更新…
        有新版本可用 (v{version})…
        結束 TailRemote
        {count} 個已連線
        就緒
        待授權
        離線
        需要 macOS 權限
        螢幕錄製
        檢視此 Mac 的螢幕畫面
        輔助使用
        遠端控制滑鼠與鍵盤
        前往授權
        已授權
        分享此 Mac
        已複製
        複製連結
        直連網路
        所有介面已啟用 · 選擇要分享的位址
        同時支援 Wi-Fi、EasyTier、NetBird 或 WireGuard
        重設存取權杖並登出現有瀏覽器
        點擊變更連接埠
        直連網路連接埠
        套用
        1024-65535（不含 17581）
        請輸入 1024 至 65535 之間的連接埠（不可為 17581）。
        遠端解鎖
        允許在 macOS 鎖定畫面遠端輸入密碼
        登入時啟動
        正在下載 v{version}… {pct}%
        正在驗證更新…
        正在安裝並重新啟動…
        已是最新版本
        TailRemote {version} 已是目前最新版本。
        好
        複製給 AI 排錯
        已複製 · 貼給 AI
        開啟直連網路
        """),
        ("ja", """
        TailRemote · ローカル
        TailRemote · {count} 件接続中
        TailRemote を開く…
        アップデートを確認…
        アップデートあり (v{version})…
        TailRemote を終了
        {count} 件接続中
        準備完了
        設定が必要
        オフライン
        macOS の権限が必要です
        画面収録
        この Mac の画面を表示
        アクセシビリティ
        マウスとキーボードを操作
        許可
        許可済み
        この Mac を共有
        コピー済み
        リンクをコピー
        ダイレクト接続
        全インターフェース有効 · 共有するアドレスを選択
        Wi-Fi、EasyTier、NetBird、WireGuard にも対応
        アクセストークンをリセットし既存ブラウザを切断
        クリックしてポートを変更
        ダイレクトネットワークポート
        適用
        1024-65535（17581 を除く）
        1024〜65535 のポートを入力してください（17581 は不可）。
        リモートロック解除
        macOS のロック画面でリモートからパスワード入力を許可
        ログイン時に起動
        v{version} をダウンロード中… {pct}%
        アップデートを検証中…
        インストールして再起動中…
        最新バージョンです
        TailRemote {version} は現在最新です。
        OK
        AI にコピーして診断
        コピー済み · AI に貼り付け
        ダイレクトネットワークを開く
        """),
        ("ko", """
        TailRemote · 로컬
        TailRemote · {count}개 연결됨
        TailRemote 열기…
        업데이트 확인…
        업데이트 가능 (v{version})…
        TailRemote 종료
        {count}개 연결됨
        준비됨
        설정 필요
        오프라인
        macOS 권한 필요
        화면 기록
        이 Mac 화면 보기
        손쉬운 사용
        마우스 및 키보드 제어
        허용
        허용됨
        이 Mac 공유
        복사됨
        링크 복사
        직접 네트워크
        모든 인터페이스 활성 · 공유할 주소 선택
        Wi-Fi, EasyTier, NetBird 또는 WireGuard 허용
        액세스 토큰 재설정 및 기존 브라우저 로그아웃
        클릭하여 포트 변경
        직접 네트워크 포트
        적용
        1024-65535 (17581 제외)
        1024~65535 사이의 포트를 입력하세요 (17581 제외).
        원격 잠금 해제
        macOS 잠금 화면에서 원격으로 암호 입력 허용
        로그인 시 실행
        v{version} 다운로드 중… {pct}%
        업데이트 확인 중…
        설치 및 재시작 중…
        최신 버전입니다
        TailRemote {version}은(는) 현재 최신 버전입니다.
        확인
        AI에 복사하여 해결
        복사됨 · AI에 붙여넣기
        직접 네트워크 열기
        """),
        ("de", """
        TailRemote · Lokal
        TailRemote · {count} verbunden
        TailRemote öffnen…
        Nach Updates suchen…
        Update verfügbar (v{version})…
        TailRemote beenden
        {count} verbunden
        Bereit
        Einrichtung
        Offline
        macOS-Berechtigungen erforderlich
        Bildschirmaufnahme
        Bildschirm anzeigen
        Bedienungshilfen
        Maus & Tastatur steuern
        Erlauben
        Erlaubt
        Diesen Mac teilen
        Kopiert
        Link kopieren
        Direktnetzwerk
        Alle Schnittstellen aktiv · Adresse zum Teilen wählen
        Auch WLAN, EasyTier, NetBird oder WireGuard zulassen
        Zugriffstoken zurücksetzen und aktive Browser abmelden
        Klicken zum Ändern des Ports
        Direct-Network-Port
        Anwenden
        1024-65535 (ohne 17581)
        Gib einen Port zwischen 1024 und 65535 ein (nicht 17581).
        Fernentsperrung
        Passworteingabe auf dem macOS-Sperrbildschirm erlauben
        Beim Start öffnen
        Lade v{version}… {pct}%
        Überprüfe Update…
        Installiere & starte neu…
        Aktuell
        TailRemote {version} ist die neueste Version.
        OK
        Für KI kopieren
        Kopiert · In KI einfügen
        Direktes Netzwerk öffnen
        """),
        ("fr", """
        TailRemote · Local
        TailRemote · {count} connecté(s)
        Ouvrir TailRemote…
        Rechercher des mises à jour…
        Mise à jour disponible (v{version})…
        Quitter TailRemote
        {count} connecté(s)
        Prêt
        Configuration
        Hors ligne
        Autorisations macOS requises
        Enregistrement d’écran
        Afficher l’écran de ce Mac
        Accessibilité
        Contrôler souris et clavier
        Autoriser
        Autorisé
        Partager ce Mac
        Copié
        Copier le lien
        Réseau direct
        Toutes les interfaces actives · choisissez une adresse
        Autoriser aussi Wi-Fi, EasyTier, NetBird ou WireGuard
        Réinitialiser le jeton et déconnecter les navigateurs
        Cliquer pour modifier le port
        Port du réseau direct
        Appliquer
        1024-65535 (hors 17581)
        Saisissez un port entre 1024 et 65535 (hors 17581).
        Déverrouillage distant
        Autoriser la saisie du mot de passe sur l’écran verrouillé
        Ouvrir au démarrage
        Téléchargement v{version}… {pct}%
        Vérification…
        Installation et redémarrage…
        À jour
        TailRemote {version} est la dernière version disponible.
        OK
        Copier pour l’IA
        Copié · Coller dans l’IA
        Ouvrir le réseau direct
        """),
        ("es", """
        TailRemote · Local
        TailRemote · {count} conectado(s)
        Abrir TailRemote…
        Buscar actualizaciones…
        Actualización disponible (v{version})…
        Salir de TailRemote
        {count} conectado(s)
        Listo
        Configuración
        Sin conexión
        Se requieren permisos de macOS
        Grabación de pantalla
        Ver la pantalla de este Mac
        Accesibilidad
        Controlar ratón y teclado
        Permitir
        Permitido
        Compartir este Mac
        Copiado
        Copiar enlace
        Red directa
        Todas las interfaces activas · elige una dirección
        Permitir también Wi-Fi, EasyTier, NetBird o WireGuard
        Restablecer token y cerrar sesiones activas
        Haz clic para cambiar el puerto
        Puerto de red directa
        Aplicar
        1024-65535 (excepto 17581)
        Introduce un puerto entre 1024 y 65535 (no 17581).
        Desbloqueo remoto
        Permitir escribir la contraseña en la pantalla bloqueada de macOS
        Iniciar al encender
        Descargando v{version}… {pct}%
        Verificando actualización…
        Instalando y reiniciando…
        Estás al día
        TailRemote {version} es la versión más reciente.
        Aceptar
        Copiar para IA
        Copiado · Pegar en IA
        Abrir red directa
        """),
        ("pt", """
        TailRemote · Local
        TailRemote · {count} conectado(s)
        Abrir TailRemote…
        Verificar atualizações…
        Atualização disponível (v{version})…
        Sair do TailRemote
        {count} conectado(s)
        Pronto
        Configurar
        Offline
        Permissões do macOS necessárias
        Gravação de Tela
        Ver a tela deste Mac
        Acessibilidade
        Controlar mouse e teclado
        Permitir
        Permitido
        Compartilhar este Mac
        Copiado
        Copiar link
        Rede direta
        Todas as interfaces ativas · escolha um endereço
        Permitir também Wi-Fi, EasyTier, NetBird ou WireGuard
        Redefinir token de acesso e desconectar navegadores
        Clique para alterar a porta
        Porta de rede direta
        Aplicar
        1024-65535 (exceto 17581)
        Digite uma porta entre 1024 e 65535 (não 17581).
        Desbloqueio remoto
        Permitir digitar sua senha na tela bloqueada do macOS
        Iniciar com o sistema
        Baixando v{version}… {pct}%
        Verificando atualização…
        Instalando e reiniciando…
        Você está atualizado
        TailRemote {version} já é a versão mais recente.
        OK
        Copiar para IA
        Copiado · Colar na IA
        Abrir rede direta
        """),
    ]
}
