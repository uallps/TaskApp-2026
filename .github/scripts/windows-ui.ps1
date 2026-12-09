# Prueba de interfaz en Windows: arranca la app, pulsa los controles y guarda
# capturas y la lista de controles en shots/.
#   windows-ui.ps1                  producto base (sin plugins)
#   windows-ui.ps1 -Traits Premium  producto Premium: prioridades y plugins de fechas y de festivos
param([string]$Traits = "")
# Los textos son controles Static (se buscan por texto); los botones con estilo
# los dibuja SwiftOpenUI (Direct2D). La ventana se coloca siempre en (0,0) con 900x700.
. "$PSScriptRoot/ui.ps1"
$traitArgs = if ($Traits) { @("--traits", $Traits) } else { @() }
swift build --product TaskApp @traitArgs
if ($LASTEXITCODE -ne 0) { throw "No compila ($Traits)" }
$bin = swift build --product TaskApp @traitArgs --show-bin-path

function Count-Text([string]$text) { @(Get-Controls $w | Where-Object { $_.Text -eq $text }).Count }
function Count-Like([string]$pattern) { @(Get-Controls $w | Where-Object { $_.Text -like $pattern }).Count }

# Clic en el botón de marcar de una fila: el botón pequeño (24 px) a la izquierda del título.
function Click-Toggle([string]$title) {
    $c = Get-Controls $w | Where-Object { $_.Text -eq $title } | Select-Object -First 1
    if (-not $c) { throw "No hay una fila '$title'" }
    $b = Get-Controls $w | Where-Object { $_.Class -eq "SwiftUICustomButton" -and $_.W -le 32 -and $_.X -lt $c.X } |
        Sort-Object { [math]::Abs(($_.Y + $_.H / 2) - ($c.Y + $c.H / 2)) } | Select-Object -First 1
    if (-not $b) { throw "No hay botón de marcar junto a '$title'" }
    Click-At ($b.X + [int]($b.W / 2)) ($b.Y + [int]($b.H / 2))
}

# Clic en una opción de la barra lateral: el texto más a la izquierda con ese nombre
# (el título de la pantalla también puede llamarse igual).
function Click-Sidebar([string]$text) {
    $c = Get-Controls $w | Where-Object { $_.Text -eq $text -or $_.Text -like "* $text" } |
        Sort-Object X | Select-Object -First 1
    if (-not $c) { return $false }
    Click-At ($c.X + [int]($c.W / 2)) ($c.Y + [int]($c.H / 2))
    return $true
}

# Fichero de fechas del plugin DueDate (la carpeta Documentos del usuario).
$due = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'due-dates.json'
function Due-Text { if (Test-Path $due) { (Get-Content $due -Raw).Trim() } else { "" } }
# Empezar sin datos guardados: cada producto se prueba desde cero.
$docs = [Environment]::GetFolderPath('MyDocuments')
Remove-Item -Force -ErrorAction SilentlyContinue (Join-Path $docs 'tasks.json'), $due

$app = Start-App "$bin\TaskApp.exe" "taskapp"
if ($app.HasExited) { throw "La app se ha cerrado al arrancar" }
$w = Get-AppWindow $app.Id
Snap $w "1-inicio"
if ((Count-Text "Preparar clase") -ne 1) { throw "No se ve la lista de tareas" }

# Productos sin el plugin de fechas: ni el detalle ni Ajustes lo muestran.
if ($Traits -ne "Premium") {
    if (-not (Click-Text $w "Revisar prácticas")) { throw "No está la fila Revisar prácticas" }
    Snap $w "2-detalle-sin-plugin"
    if ((Count-Text "Fecha de vencimiento") -ne 0) { throw "Sin el plugin, el detalle no debería tener fecha" }
    if (-not (Click-Text $w "← Back")) { if (-not (Click-Text $w "Back")) { throw "No hay botón para volver" } }
    if (-not (Click-Sidebar "Ajustes")) { throw "No está Ajustes en la barra lateral" }
    Snap $w "3-ajustes-sin-plugin"
    if ((Count-Text "Mostrar fechas de vencimiento") -ne 0) { throw "Sin el plugin, Ajustes no debería tener su interruptor" }
    if (Test-Path $due) { throw "Sin el plugin no debería existir $due" }
    Stop-Process -Id $app.Id -Force
    Write-Host "Prueba de Windows superada (base, sin plugins)"
    exit 0
}

# Marcar desde la fila no abre el detalle.
Click-Toggle "Publicar materiales"; Snap $w "2-tercera-marcada"
if ((Count-Text "Publicar materiales") -ne 1) { throw "Al marcar la fila se ha salido de la lista" }

# Detalle: escribir no debe volver a la lista (fallo de SwiftOpenUI con @Observable, ya arreglado).
if (-not (Click-Text $w "Revisar prácticas")) { throw "No está la fila Revisar prácticas" }
Snap $w "3-detalle"
if (-not (Click-Class $w "Edit")) { throw "El detalle no tiene campo de título" }
Send-Text "{END} hoy"; Snap $w "4-detalle-editado"
if (-not (Click-Class $w "Edit")) { throw "Al escribir se ha salido del detalle" }
# Plugin DueDate: poner una fecha desde el detalle.
if ((Count-Like "Vence:*") -ne 0) { throw "Al empezar no debería haber fechas" }
if (-not (Click-Text $w "Fecha de vencimiento")) { throw "El detalle no tiene el interruptor del plugin" }
Snap $w "4b-detalle-con-fecha"
if ((Due-Text) -notlike "*taskID*") { throw "El plugin no ha guardado la fecha: '$(Due-Text)'" }
if (-not (Click-Text $w "← Back")) { if (-not (Click-Text $w "Back")) { throw "No hay botón para volver" } }
Snap $w "5-lista-tras-volver"
if ((Count-Text "Revisar prácticas hoy") -ne 1) { throw "La lista no muestra el título editado" }

# Ajustes: apagar las fechas y comprobarlo en la lista.
if ((Count-Like "Vence:*") -ne 1) { throw "La fila debería mostrar la fecha puesta en el detalle" }
if (-not (Click-Sidebar "Ajustes")) { throw "No está Ajustes en la barra lateral" }
Snap $w "6-ajustes"
if (-not (Click-Text $w "Mostrar fechas de vencimiento")) { throw "No está el ajuste de fechas" }
Snap $w "7-sin-fechas"
if (-not (Click-Sidebar "Tareas")) { throw "No está Tareas en la barra lateral" }
Snap $w "8-tareas-sin-fechas"
if ((Count-Like "Vence:*") -ne 0) { throw "Con el ajuste apagado no debería verse ninguna fecha" }

# Al volver a abrir se conservan las tareas y los ajustes.
Stop-Process -Id $app.Id -Force; Start-Sleep -Seconds 2
$app = Start-App "$bin\TaskApp.exe" "taskapp2"
if ($app.HasExited) { throw "La app se ha cerrado al volver a abrirla" }
$w = Get-AppWindow $app.Id
Snap $w "9-tras-reiniciar"
if ((Count-Text "Revisar prácticas hoy") -ne 1) { throw "No se ha conservado el título editado" }
if ((Count-Like "Vence:*") -ne 0) { throw "No se ha conservado el ajuste de fechas" }
if ((Due-Text) -notlike "*taskID*") { throw "Se ha perdido la fecha al reiniciar" }

# Observador: al borrar la tarea con el menú contextual, el plugin borra su fecha.
if (-not (Click-Text $w "Revisar prácticas hoy" -Right)) { throw "No está la fila para borrar" }
Snap $w "10-menu"
Send-Text "{DOWN}{ENTER}"; Snap $w "11-borrada"
if ((Count-Text "Revisar prácticas hoy") -ne 0) { throw "No se ha borrado la tarea" }
Write-Host "due-dates.json: $(Due-Text)"
if ((Due-Text) -ne "[]") { throw "El plugin no ha borrado la fecha de la tarea borrada" }
Stop-Process -Id $app.Id -Force; Start-Sleep -Seconds 2

# Plugin Festivos: una tarea que vence el día de Navidad. Los festivos llegan de internet.
$id = "11111111-2222-3333-4444-555555555555"
'[{"id":"' + $id + '","title":"Entregar las actas","isCompleted":false}]' | Set-Content (Join-Path $docs 'tasks.json') -Encoding utf8
# JSONEncoder guarda las fechas en segundos desde el 1-1-2001: 25-12-2026 a las 12:00.
$utc = [DateTimeKind]::Utc
$navidad = [int64]([datetime]::new(2026, 12, 25, 12, 0, 0, $utc) - [datetime]::new(2001, 1, 1, 0, 0, 0, $utc)).TotalSeconds
'[{"taskID":"' + $id + '","date":' + $navidad + '}]' | Set-Content $due -Encoding utf8
$app = Start-App "$bin\TaskApp.exe" "taskapp3"
if ($app.HasExited) { throw "La app se ha cerrado al abrirla con una tarea en festivo" }
$w = Get-AppWindow $app.Id
# Las fechas siguen apagadas de antes: sin fechas a la vista, Festivos no avisa.
if ((Count-Like "Festivo:*") -ne 0) { throw "Con las fechas apagadas no debería avisar de festivos" }
if (-not (Click-Sidebar "Ajustes")) { throw "No está Ajustes en la barra lateral" }
Snap $w "12-ajustes-festivos"
if ((Count-Text "Avisar de festivos") -ne 1) { throw "Ajustes no tiene el interruptor del plugin de festivos" }
if (-not (Click-Text $w "Mostrar fechas de vencimiento")) { throw "No está el ajuste de fechas" }
if (-not (Click-Sidebar "Tareas")) { throw "No está Tareas en la barra lateral" }
Start-Sleep -Seconds 4
Snap $w "13-festivo-en-la-fila"
if ((Count-Like "Festivo: Navidad*") -ne 1) { throw "La fila no avisa de que la tarea vence en festivo" }
if (-not (Click-Text $w "Entregar las actas")) { throw "No está la fila Entregar las actas" }
Snap $w "14-festivo-en-el-detalle"
if ((Count-Like "Ese día es festivo: Navidad*") -ne 1) { throw "El detalle no avisa del festivo" }

Stop-Process -Id $app.Id -Force
Write-Host "Prueba de Windows superada"
