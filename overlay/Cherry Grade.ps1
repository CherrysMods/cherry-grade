# ====================================================================
#  CHERRY GRADE - OVERLAY, by Cherry
#
#  Draws the grade menu of Cherry's excavators on top of Dirt Town, at the
#  top right. It only reads the game's own log file, in your
#  AppData\Roaming\Dirt Town folder, where the excavator writes what its menu shows.
#
#  Open the menu and the mouse pointer is free: click the + and - buttons.
#  A click presses one of the keys F13 to F17 in the game for you. Nothing
#  else is ever pressed. While the menu is shut, clicks go through it.
#
#  It does not go online, does not listen to what you type in the game and
#  changes no file but its own "overlay log.txt". This is plain text: open
#  it in Notepad to read all of it.
# ====================================================================

$ErrorActionPreference = 'Stop'
$Here = $PSScriptRoot
$LogFolder = Join-Path $env:APPDATA 'Dirt Town\*\log'
$ErrFile = Join-Path $Here 'overlay error.txt'
$NoteFile = Join-Path $Here 'overlay log.txt'
function Write-Note($text) { try { Add-Content -LiteralPath $NoteFile -Encoding ASCII -Value "$(Get-Date -Format 'HH:mm:ss.fff')  $text" } catch { } }
try { Set-Content -LiteralPath $NoteFile -Encoding ASCII -Value "Cherry Grade overlay 3, $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" } catch { }
$Ci = [System.Globalization.CultureInfo]::InvariantCulture

trap {
    try { Set-Content -LiteralPath $ErrFile -Encoding ASCII -Value "$(Get-Date)  $($_.Exception.Message)  (line $($_.InvocationInfo.ScriptLineNumber))" } catch { }
    exit 1
}

# Only one at a time.
$first = $false
$mutex = New-Object System.Threading.Mutex($true, 'CherryGradeOverlay1', [ref]$first)
if (-not $first) { exit }

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

# Windows calls: where the game's window is, whether it is in front, and letting clicks through this one.
Add-Type -Namespace CherryGrade -Name Win -MemberDefinition @'
[StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out RECT rect);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr window, int index);
[DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr window, int index, int value);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr window);
[DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr window);
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr window, IntPtr process);
[DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
[DllImport("user32.dll")] public static extern bool AttachThreadInput(uint from, uint to, bool attach);
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr window, uint message, IntPtr w, IntPtr l);
[DllImport("user32.dll")] public static extern void keybd_event(byte key, byte scan, uint flags, UIntPtr extra);
public static void Take(IntPtr window) {
    uint me = GetCurrentThreadId(), other = GetWindowThreadProcessId(GetForegroundWindow(), IntPtr.Zero);
    bool tied = other != 0 && other != me && AttachThreadInput(me, other, true);
    BringWindowToTop(window); SetForegroundWindow(window);
    if (tied) AttachThreadInput(me, other, false);
}
'@

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Cherry Grade" Width="380" SizeToContent="Height" Left="-2000" Top="0" WindowStyle="None" ResizeMode="NoResize"
        AllowsTransparency="True" Background="Transparent" Topmost="True" ShowInTaskbar="False" ShowActivated="False"
        FontFamily="Segoe UI">
  <Border x:Name="Card" CornerRadius="8" Background="#E6191C20" BorderBrush="#FF3A4048" BorderThickness="1" Padding="14,10,14,12">
    <StackPanel>
      <DockPanel>
        <Border DockPanel.Dock="Right" x:Name="Shut" CornerRadius="3" Background="#FF3A4048" Padding="9,2,9,2" Margin="8,0,0,0" Cursor="Hand">
          <TextBlock Text="X" FontSize="12" FontWeight="Bold" Foreground="#FFFFFFFF"/>
        </Border>
        <Border DockPanel.Dock="Right" x:Name="StateBox" CornerRadius="3" Background="#FF3A4048" Padding="8,2,8,2">
          <TextBlock x:Name="State" Text="OFF" FontSize="12" FontWeight="Bold" Foreground="#FFFFFFFF"/>
        </Border>
        <TextBlock x:Name="Who" Text="GRADE" FontSize="14" FontWeight="Bold" Foreground="#FFF2B632" VerticalAlignment="Center"/>
      </DockPanel>
      <TextBlock x:Name="What" FontSize="12" Foreground="#FFB9C0C8" TextWrapping="Wrap" Margin="0,3,0,6"/>
      <TextBlock x:Name="Big" FontSize="30" FontWeight="Bold" Foreground="#FFFFFFFF" HorizontalAlignment="Center"/>
      <Canvas x:Name="View" Width="350" Height="74" ClipToBounds="True" Margin="0,2,0,2">
        <Rectangle Canvas.Left="0" Canvas.Top="37" Width="350" Height="37" Fill="#FF2A2F36"/>
        <Line X1="0" X2="350" Y1="37" Y2="37" Stroke="#FF3FA7F5" StrokeThickness="2"/>
        <Line x:Name="Edge" X1="85" X2="265" Y1="37" Y2="37" Stroke="#FFF2B632" StrokeThickness="6" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
      </Canvas>
      <Canvas x:Name="Side" Width="350" Height="112" ClipToBounds="True" Margin="0,2,0,0" Background="#FF22303C" Visibility="Collapsed">
        <Polygon x:Name="SGround" Fill="#FF7A5B3A"/>
        <Polygon x:Name="SUnder" Fill="#66101418"/>
        <Polyline x:Name="SBank" Stroke="#88FFFFFF" StrokeThickness="1" StrokeDashArray="4 4"/>
        <Polyline x:Name="SLine" Stroke="#FF3FA7F5" StrokeThickness="3"/>
        <Polygon x:Name="SBucket" Fill="#FFF2B632" Stroke="#FF14171A" StrokeThickness="1"/>
        <TextBlock Canvas.Left="6" Canvas.Top="3" FontSize="10" Foreground="#FFB9C0C8" Text="SIDE"/>
        <TextBlock x:Name="SText" Canvas.Right="6" Canvas.Top="2" FontSize="12" FontWeight="SemiBold" Foreground="#FFFFFFFF"/>
      </Canvas>
      <Canvas x:Name="Cross" Width="350" Height="100" ClipToBounds="True" Margin="0,4,0,2" Background="#FF22303C" Visibility="Collapsed">
        <Polygon x:Name="XGround" Fill="#FF7A5B3A"/>
        <Polygon x:Name="XUnder" Fill="#66101418"/>
        <Polyline x:Name="XLine" Stroke="#FF3FA7F5" StrokeThickness="3" StrokeLineJoin="Round"/>
        <Polyline x:Name="XBucket" Stroke="#FFF2B632" StrokeThickness="6" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
        <TextBlock Canvas.Left="6" Canvas.Top="3" FontSize="10" Foreground="#FFB9C0C8" Text="END"/>
        <TextBlock x:Name="XText" Canvas.Right="6" Canvas.Top="2" FontSize="12" FontWeight="SemiBold" Foreground="#FFFFFFFF"/>
      </Canvas>
      <Grid>
        <TextBlock x:Name="LeftT" FontSize="14" FontWeight="SemiBold" Foreground="#FFFFFFFF" HorizontalAlignment="Left"/>
        <TextBlock x:Name="TiltT" FontSize="12" Foreground="#FFB9C0C8" HorizontalAlignment="Center" VerticalAlignment="Center"/>
        <TextBlock x:Name="RightT" FontSize="14" FontWeight="SemiBold" Foreground="#FFFFFFFF" HorizontalAlignment="Right"/>
      </Grid>
      <StackPanel x:Name="Rows" Margin="0,8,0,0"/>
      <TextBlock x:Name="Hint" FontSize="11" Foreground="#FF8A929B" TextWrapping="Wrap" Margin="0,6,0,0" Text="Click - and +, hold to go faster. Mouse gone? Close the menu and open it again."/>
    </StackPanel>
  </Border>
</Window>
'@
$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
foreach ($n in 'Card', 'StateBox', 'State', 'Who', 'What', 'Big', 'View', 'Edge', 'LeftT', 'TiltT', 'RightT', 'Rows', 'Shut', 'Hint', 'Side', 'SGround', 'SUnder', 'SBank', 'SLine', 'SBucket', 'SText', 'Cross', 'XGround', 'XUnder', 'XLine', 'XBucket', 'XText') { $ui[$n] = $win.FindName($n) }

function New-Brush($hex) {
    $b = New-Object System.Windows.Media.SolidColorBrush ([System.Windows.Media.ColorConverter]::ConvertFromString($hex))
    $b.Freeze()
    return $b
}
$White = New-Brush '#FFFFFFFF'; $Grey = New-Brush '#FFB9C0C8'; $Green = New-Brush '#FF35C46A'; $Amber = New-Brush '#FFF2B632'
$Red = New-Brush '#FFE5484D'; $Blue = New-Brush '#FF3FA7F5'; $Plain = New-Brush '#FF3A4048'; $None = New-Brush '#00000000'; $Dark = New-Brush '#FF14171A'

# The menu's lines, made once and filled in as they come: a name, a minus, what it is set to and a plus.
function New-Button($text, $row, $way, $wide) {
    $b = New-Object System.Windows.Controls.Border
    $b.CornerRadius = New-Object System.Windows.CornerRadius 4
    $b.Background = $Plain; $b.Width = $wide; $b.Height = 24
    $b.Cursor = [System.Windows.Input.Cursors]::Hand
    $b.Tag = "$row|$way"
    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = $text; $t.FontSize = 15; $t.FontWeight = 'Bold'; $t.Foreground = $White
    $t.HorizontalAlignment = 'Center'; $t.VerticalAlignment = 'Center'
    $b.Child = $t
    $b.Add_MouseEnter({ param($from, $e) $from.Background = $Blue })
    $b.Add_MouseLeave({ param($from, $e) $from.Background = $Plain })
    $b.Add_MouseLeftButtonDown({
        param($from, $e)
        $part = $from.Tag.Split('|')
        [void]$from.CaptureMouse()
        Start-Click ([int]$part[0]) ([int]$part[1])
        $e.Handled = $true
    })
    $b.Add_MouseLeftButtonUp({ param($from, $e) $from.ReleaseMouseCapture(); Stop-Click; $e.Handled = $true })
    return $b
}
$lines = @()
for ($i = 1; $i -le 12; $i++) {
    $box = New-Object System.Windows.Controls.Border
    $box.CornerRadius = New-Object System.Windows.CornerRadius 3
    $box.Padding = New-Object System.Windows.Thickness 6, 2, 4, 2
    $dock = New-Object System.Windows.Controls.DockPanel
    $plus = New-Button '+' $i 1 30
    $minus = New-Button '-' $i -1 30
    $value = New-Object System.Windows.Controls.TextBlock
    $value.FontSize = 12; $value.FontWeight = 'SemiBold'; $value.Width = 148; $value.TextAlignment = 'Center'; $value.VerticalAlignment = 'Center'
    foreach ($part in $plus, $value, $minus) {
        [System.Windows.Controls.DockPanel]::SetDock($part, [System.Windows.Controls.Dock]::Right)
        [void]$dock.Children.Add($part)
    }
    $name = New-Object System.Windows.Controls.TextBlock
    $name.FontSize = 12; $name.VerticalAlignment = 'Center'
    [void]$dock.Children.Add($name)
    $box.Child = $dock
    $box.Visibility = 'Collapsed'
    [void]$ui.Rows.Children.Add($box)
    $lines += @{ box = $box; name = $name; value = $value }
}

# A click: the menu is taken to that line first, then + or - is pressed for as long as the mouse button is down.
$KeyUp = 0x7C; $KeyDown = 0x7D; $KeyMore = 0x7E; $KeyLess = 0x7F; $KeyMenu = 0x80      # F13 to F17
$Scan = @{ 0x7C = 0x64; 0x7D = 0x65; 0x7E = 0x66; 0x7F = 0x67; 0x80 = 0x68 }
$script:direct = $true      # straight to the game's window; should it not listen, by putting the game in front for a moment
$script:held = 0; $script:job = $null; $script:row = 1; $script:count = 10; $script:open = $false; $script:me = [IntPtr]::Zero; $script:grab = 0

function Send-Key($key, $down) {
    $scan = $Scan[$key]
    if ($script:direct) {
        $l = [long]1 -bor ([long]$scan -shl 16)
        if (-not $down) { $l = $l -bor 0xC0000000L }
        $message = if ($down) { 0x100 } else { 0x101 }
        [void][CherryGrade.Win]::PostMessage($script:game.MainWindowHandle, $message, [IntPtr]$key, [IntPtr]$l)
    }
    else {
        if ($down) {
            [CherryGrade.Win]::Take($script:game.MainWindowHandle)
            [System.Threading.Thread]::Sleep(60)
        }
        $flags = if ($down) { 0 } else { 2 }
        [CherryGrade.Win]::keybd_event([byte]$key, [byte]$scan, $flags, [UIntPtr]::Zero)
    }
}
function Press-Once($key) {
    Send-Key $key $true
    [System.Threading.Thread]::Sleep(45)
    Send-Key $key $false
    [System.Threading.Thread]::Sleep(45)
}
function Start-Click($row, $way) {
    if (-not $script:game -or -not $script:open) { return }
    if ($script:held) { Send-Key $script:held $false; $script:held = 0 }
    $script:job = @{ row = $row; way = $way; up = $false; tries = 0; next = Get-Date }
    Step-Click
}
function Stop-Click {
    if ($script:held) {
        $left = 50 - ((Get-Date) - $script:since).TotalMilliseconds
        if ($left -gt 0) { [System.Threading.Thread]::Sleep([int]$left) }
        Send-Key $script:held $false
        $script:held = 0
        if (-not $script:direct) { $script:grab = 3 }
    }
    elseif ($script:job) { $script:job.up = $true }
}
function Step-Click {
    $j = $script:job
    if (-not $j) { return }
    if ($script:row -ne $j.row) {
        if ((Get-Date) -lt $j.next) { return }
        if ($j.tries -ge 3) {
            Write-Note "no answer, wanted line $($j.row), the menu is on $($script:row), direct $($script:direct)"
            if ($script:direct) { $script:direct = $false; $j.tries = 0 } else { $script:job = $null; $script:grab = 3; return }
        }
        $j.tries++
        $n = ($j.row - $script:row + $script:count) % $script:count
        if ($n -le $script:count / 2) { for ($i = 0; $i -lt $n; $i++) { Press-Once $KeyDown } }
        else { for ($i = 0; $i -lt $script:count - $n; $i++) { Press-Once $KeyUp } }
        $j.next = (Get-Date).AddMilliseconds(600)      # the game tells the new line before then
        return
    }
    $script:job = $null
    $key = if ($j.way -gt 0) { $KeyMore } else { $KeyLess }
    Send-Key $key $true
    $script:held = $key; $script:since = Get-Date
    if ($j.up) { Stop-Click }
}
function Set-Open($now) {
    if ($now -eq $script:open) { return }
    $script:open = $now
    Write-Note "menu open: $now"
    $style = [CherryGrade.Win]::GetWindowLong($script:me, -20)
    if ($now) { $style = $style -band (-bnot (0x20 -bor 0x08000000)); $script:grab = 15 }
    else { $style = $style -bor 0x20 -bor 0x08000000; $script:grab = 0; $script:job = $null; $script:held = 0 }
    [void][CherryGrade.Win]::SetWindowLong($script:me, -20, $style)
    $ui.Shut.Visibility = if ($now) { 'Visible' } else { 'Collapsed' }
    $ui.Hint.Visibility = $ui.Shut.Visibility
    if (-not $now -and $script:game -and [CherryGrade.Win]::GetForegroundWindow() -eq $script:me) { [CherryGrade.Win]::Take($script:game.MainWindowHandle) }
}
function Get-Mouse {      # the game keeps the pointer while it is in front, so the menu comes in front instead
    if ($script:grab -le 0 -or -not $script:open) { return }
    $script:grab--
    if ([CherryGrade.Win]::GetForegroundWindow() -eq $script:me) { $script:grab = 0; return }
    [CherryGrade.Win]::Take($script:me)
    if ([CherryGrade.Win]::GetForegroundWindow() -eq $script:me) {
        $script:grab = 0
        Write-Note 'the mouse is the menu''s'
        $r = New-Object CherryGrade.Win+RECT
        if ([CherryGrade.Win]::GetWindowRect($script:me, [ref]$r)) { [void][CherryGrade.Win]::SetCursorPos([int](($r.Left + $r.Right) / 2), [int](($r.Top + $r.Bottom) / 2)) }
    }
    elseif ($script:grab -eq 0) { Write-Note 'could not get the mouse' }
}

function Show-Edge($mm) {
    $m = $mm / 1000
    if ([math]::Abs($m) -lt 0.0125) { return '0.00' }
    return $m.ToString('+0.00;-0.00', $Ci)
}

function Show-Line($text) {
    $p = $text.Split('|')
    if ($p.Length -lt 12 -or $p[1] -ne '1') { $script:wanted = $false; $script:pic = $null; $script:sg = $null; $script:xg = $null; Set-Open $false; return }
    $script:wanted = $true
    $open = $p[3] -eq '1'; $script:row = [int]$p[4]; $on = $p[5] -eq '1'; $locked = $p[6] -eq '1'; $over = $p[7] -eq '1'
    $ui.Who.Text = "GRADE   $($p[2])"
    $ui.What.Text = $p[11]
    $ui.TiltT.Text = ''
    $has = $on -and $p[8] -ne '-'
    if ($has) {
        $l = [double]::Parse($p[8], $Ci); $r = [double]::Parse($p[9], $Ci)
        $low = [math]::Min($l, $r) / 1000
        if ([math]::Abs($low) -le 0.03) { $ui.Big.Text = 'ON GRADE'; $ui.Big.Foreground = $Green }
        elseif ($low -gt 0) { $ui.Big.Text = $low.ToString('0.00', $Ci) + ' m above'; $ui.Big.Foreground = $White }
        else { $ui.Big.Text = (-$low).ToString('0.00', $Ci) + ' m below'; $ui.Big.Foreground = $Red }
        $ui.Edge.Y1 = [math]::Max(-10, [math]::Min(70, 34 - $l / 1000 * 110))
        $ui.Edge.Y2 = [math]::Max(-10, [math]::Min(70, 34 - $r / 1000 * 110))
        $ui.LeftT.Text = Show-Edge $l; $ui.RightT.Text = Show-Edge $r
        $ui.TiltT.Text = "tilt $($p[10]) deg"
        if ($locked) { $ui.State.Text = 'LOCKED ON'; $ui.StateBox.Background = $Green }
        elseif ($over) { $ui.State.Text = 'HOLDING'; $ui.StateBox.Background = $Blue }
        else { $ui.State.Text = 'ON'; $ui.StateBox.Background = $Blue }
        $ui.View.Visibility = if ($script:pic) { 'Collapsed' } else { 'Visible' }
    }
    else {
        $ui.Big.Text = ''
        $ui.LeftT.Text = ''; $ui.RightT.Text = ''
        $ui.View.Visibility = 'Collapsed'
        if ($on) { $ui.State.Text = 'PAUSED' } else { $ui.State.Text = 'OFF'; $ui.What.Text = $p[11] + '.  Press Hold grade to switch on.' }
        $ui.StateBox.Background = $Plain
    }
    Set-Open $open
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $f = $lines[$i]
        $f.box.Visibility = if ($open -and $f.name.Text -and $i -lt $script:count) { 'Visible' } else { 'Collapsed' }
        if (-not $open) { continue }
        if ($i + 1 -eq $script:row) { $f.box.Background = $Amber; $f.name.Foreground = $Dark; $f.value.Foreground = $Dark }
        else { $f.box.Background = $None; $f.name.Foreground = $Grey; $f.value.Foreground = $White }
    }
}

function Show-Rows($text) {      # CGR, the first row told here, how many there are, then name=value for each
    $p = $text.Split('|')
    if ($p.Length -lt 4) { return }
    $script:count = [int]$p[2]
    for ($k = 3; $k -lt $p.Length; $k++) {
        $f = $lines[[int]$p[1] + $k - 4]
        $cut = $p[$k].IndexOf('=')
        if (-not $f -or $cut -lt 1) { continue }
        $f.name.Text = $p[$k].Substring(0, $cut); $f.value.Text = $p[$k].Substring($cut + 1)
        $f.box.Visibility = if ($script:open) { 'Visible' } else { 'Collapsed' }
    }
}

# The picture: the design in blue, the ground in brown and the bucket in yellow, from the side and from the end.
# CGV is the design and the bucket, CGG is the lie of the ground. Everything is in metres from where the design was aimed.
$script:pic = $null; $script:now = $null; $script:sg = $null; $script:xg = $null; $script:drawn = ''
function Read-Picture($text) {
    $p = $text.Split('|')
    if ($p[0] -eq 'CGV') {
        if ($p.Length -lt 15) { $script:pic = $null; $script:now = $null; return }
        $v = New-Object double[] 14
        for ($i = 0; $i -lt 14; $i++) { $v[$i] = [double]::Parse($p[$i + 1], $Ci) }
        for ($i = 1; $i -lt 4; $i++) { $v[$i] /= 1000 }
        for ($i = 4; $i -lt 14; $i++) { $v[$i] /= 100 }
        if (-not $script:now -or $script:now[0] -ne $v[0] -or [math]::Abs($script:now[6] - $v[6]) + [math]::Abs($script:now[10] - $v[10]) -gt 3) { $script:now = $v.Clone() }
        $script:pic = $v
    }
    elseif ($p.Length -ge 5) {
        $h = @(); foreach ($x in $p[4].Split(',')) { $h += [double]::Parse($x, $Ci) / 100 }
        $g = @{ from = [double]::Parse($p[2], $Ci) / 100; step = [double]::Parse($p[3], $Ci) / 100; h = $h }
        if ($p[1] -eq 'S') { $script:sg = $g } else { $script:xg = $g }
    }
}
function Get-Shape($v, $x) {      # how high the design is over the middle of its bottom, this far to the side
    if ($v[0] -lt 3) { return $v[2] * $x }
    $far = [math]::Max(0, [math]::Abs($x) - $v[4] / 2)
    if ($v[5] -le 0) { return $far * $v[3] }
    return [math]::Min($v[5], $far * $v[3])
}
function Get-Ground($g, $x) {
    if (-not $g -or $g.h.Count -lt 2) { return $null }
    $at = ($x - $g.from) / $g.step
    $i = [int][math]::Floor($at)
    if ($i -lt 0 -or $i -ge $g.h.Count - 1) { return $null }
    $y = $g.h[$i] + ($g.h[$i + 1] - $g.h[$i]) * ($at - $i)
    if ([math]::Abs($y) -gt 50) { return $null }
    return $y
}
function Join-Points($list, $cx, $cy, $scale, $high) {      # metres to the picture's own places
    $out = New-Object System.Text.StringBuilder
    foreach ($q in $list) {
        $x = 175 + ($q[0] - $cx) * $scale; $y = $high / 2 - ($q[1] - $cy) * $scale
        [void]$out.Append([string]::Format($Ci, '{0:0.0},{1:0.0} ', [math]::Max(-900, [math]::Min(1300, $x)), [math]::Max(-900, [math]::Min(1300, $y))))
    }
    return $out.ToString().Trim()
}
function Get-Percent($x, $up, $down) {
    if ([math]::Abs($x) -lt 0.0005) { return 'level' }
    return [string]::Format($Ci, '{0:0.0}% {1}  1:{2:0.#}', [math]::Abs($x) * 100, $(if ($x -gt 0) { $up } else { $down }), 1 / [math]::Abs($x))
}
function Get-Picture($v) {
    $r = @{ SGround = ''; XGround = ''; SBank = '' }
    $mid = ($v[10] + $v[12]) / 2
    # from the side, the way the design runs to the right
    $s = 35; $cx = $v[6]
    $base = $v[1] * $cx + $(if ($v[0] -lt 3) { $v[2] * $mid } else { 0 })
    $lift = $v[7] - $base
    $cy = $base + [math]::Max(-0.4, [math]::Min(1.7, $lift / 2 + 0.25))
    $a = $cx - 5.5; $b = $cx + 5.5; $ya = $base - 5.5 * $v[1]; $yb = $base + 5.5 * $v[1]
    $r.SLine = Join-Points @(@($a, $ya), @($b, $yb)) $cx $cy $s 112
    $r.SUnder = Join-Points @(@($a, $ya), @($b, $yb), @($b, ($cy - 9)), @($a, ($cy - 9))) $cx $cy $s 112
    if ($v[0] -ge 3 -and $v[5] -gt 0) { $r.SBank = Join-Points @(@($a, ($ya + $v[5])), @($b, ($yb + $v[5]))) $cx $cy $s 112 }
    $g = $script:sg
    if ($g) {
        $list = @(, @($g.from, ($cy - 9)))
        for ($i = 0; $i -lt $g.h.Count; $i++) { $list += , @(($g.from + $i * $g.step), $g.h[$i]) }
        $list += , @(($g.from + ($g.h.Count - 1) * $g.step), ($cy - 9))
        $r.SGround = Join-Points $list $cx $cy $s 112
    }
    # the bucket: its edge, its pin and the round of its back
    $ex = $v[6]; $ey = $v[7]; $dx = $v[8] - $ex; $dy = $v[9] - $ey
    $r.SBucket = Join-Points @(@($ex, $ey), @(($ex + 0.45 * $dx - 0.10 * $dy), ($ey + 0.45 * $dy + 0.10 * $dx)), @(($ex + $dx), ($ey + $dy)), @(($ex + 0.95 * $dx + 0.35 * $dy), ($ey + 0.95 * $dy - 0.35 * $dx)), @(($ex + 0.55 * $dx + 0.50 * $dy), ($ey + 0.55 * $dy - 0.50 * $dx)), @(($ex + 0.20 * $dx + 0.32 * $dy), ($ey + 0.20 * $dy - 0.32 * $dx))) $cx $cy $s 112
    $r.SText = Get-Percent $v[1] 'up' 'down'
    # from the end, looking the way the design runs
    $top = if ($v[0] -ge 3 -and $v[3] -gt 0) { $v[4] / 2 + [math]::Max(0, $v[5]) / $v[3] } else { 0 }
    $cx = if ($v[0] -ge 3 -and [math]::Abs($mid) -lt 4) { 0 } else { $mid }
    $span = [math]::Max(3, [math]::Max($top + 0.8, [math]::Max([math]::Abs($v[10] - $cx), [math]::Abs($v[12] - $cx)) + 0.3))
    $s = 175 / $span
    $off = $v[1] * $v[6]      # the design where the bucket is along it
    $mine = $off + (Get-Shape $v $mid)
    $lift = ($v[11] + $v[13]) / 2 - $mine
    $half = 50 / $s
    $cy = if ($v[0] -ge 3) { $off + [math]::Max(0, $v[5]) / 2 } else { $mine }
    $cy += [math]::Max(0, [math]::Min($half * 0.55, $lift / 2))
    $xs = @(($cx - 20), ($cx + 20))
    if ($v[0] -ge 3) { $xs += (-$top), ($top), (-$v[4] / 2), ($v[4] / 2), 0 }
    $list = @(); foreach ($x in ($xs | Sort-Object)) { $list += , @($x, ($off + (Get-Shape $v $x))) }
    $r.XLine = Join-Points $list $cx $cy $s 100
    $r.XUnder = Join-Points ($list + , @(($cx + 20), ($cy - 9)) + , @(($cx - 20), ($cy - 9))) $cx $cy $s 100
    $g = $script:xg
    if ($g) {
        $list = @(, @($g.from, ($cy - 9)))
        for ($i = 0; $i -lt $g.h.Count; $i++) { $list += , @(($g.from + $i * $g.step), $g.h[$i]) }
        $list += , @(($g.from + ($g.h.Count - 1) * $g.step), ($cy - 9))
        $r.XGround = Join-Points $list $cx $cy $s 100
    }
    $r.XBucket = Join-Points @(@($v[10], $v[11]), @($v[12], $v[13])) $cx $cy $s 100
    $r.XText = ''
    $y = Get-Ground $script:sg $v[6]
    if ($null -ne $y) {
        $dig = $y - $mine
        $r.XText = if ($dig -gt 0.02) { [string]::Format($Ci, 'dig {0:0.00} m here', $dig) } elseif ($dig -lt -0.02) { [string]::Format($Ci, 'fill {0:0.00} m here', -$dig) } else { 'on grade here' }
    }
    return $r
}
function Show-Picture {
    if (-not $script:pic) { $ui.Side.Visibility = 'Collapsed'; $ui.Cross.Visibility = 'Collapsed'; return }
    for ($i = 1; $i -lt 14; $i++) { $script:now[$i] += ($script:pic[$i] - $script:now[$i]) * 0.35 }
    $r = Get-Picture $script:now
    foreach ($n in 'SGround', 'SUnder', 'SBank', 'SLine', 'SBucket', 'XGround', 'XUnder', 'XLine', 'XBucket') { $ui[$n].Points = [System.Windows.Media.PointCollection]::Parse($r[$n]) }
    $ui.SText.Text = $r.SText; $ui.XText.Text = $r.XText
    $ui.Side.Visibility = 'Visible'; $ui.Cross.Visibility = 'Visible'; $ui.View.Visibility = 'Collapsed'
}

# The game's log: the newest one, read from its end as it grows.
$script:stream = $null; $script:path = ''; $script:tail = ''; $script:wanted = $false; $script:heard = [DateTime]::MinValue
$script:game = $null; $script:seen = $false; $script:began = Get-Date; $script:placed = ''
$utf = New-Object System.Text.UTF8Encoding $false
$bytes = New-Object byte[] 65536

function Find-Log {
    $new = Get-ChildItem -Path (Join-Path $LogFolder 'run.*.log') -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $new -or $new.FullName -eq $script:path) { return }
    if ($script:stream) { $script:stream.Dispose(); $script:stream = $null }
    try {
        $script:stream = New-Object System.IO.FileStream ($new.FullName, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, ([System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete))
        [void]$script:stream.Seek(0, [System.IO.SeekOrigin]::End)
        $script:path = $new.FullName; $script:tail = ''
    }
    catch { $script:stream = $null; $script:path = '' }
}

function Read-Log {
    if (-not $script:stream) { return }
    $text = $script:tail
    while (($n = $script:stream.Read($bytes, 0, $bytes.Length)) -gt 0) { $text += $utf.GetString($bytes, 0, $n) }
    $end = $text.LastIndexOf("`n")
    if ($end -lt 0) { $script:tail = $text; return }
    $script:tail = $text.Substring($end + 1)
    $whole = $text.Substring(0, $end)
    foreach ($line in $whole.Split("`n")) {
        $at = $line.IndexOf('print: CG')
        if ($at -lt 0) { continue }
        $line = $line.Substring($at + 7).TrimEnd()
        if ($line.StartsWith('CGM|')) { $script:heard = Get-Date; Show-Line $line }
        elseif ($line.StartsWith('CGR|')) { $script:heard = Get-Date; Show-Rows $line }
        elseif ($line.StartsWith('CGV|') -or $line.StartsWith('CGG|')) { $script:heard = Get-Date; Read-Picture $line }
    }
}

function Set-Place {
    $r = New-Object CherryGrade.Win+RECT
    if (-not [CherryGrade.Win]::GetWindowRect($script:game.MainWindowHandle, [ref]$r)) { return }
    $source = [System.Windows.PresentationSource]::FromVisual($win)
    if (-not $source) { return }
    $scale = $source.CompositionTarget.TransformFromDevice.M11
    $left = $r.Right * $scale - $win.Width - 16
    $top = $r.Top * $scale + 90
    if ("$left $top" -ne $script:placed) { $win.Left = $left; $win.Top = $top; $script:placed = "$left $top" }
}

$win.Add_SourceInitialized({
    $h = (New-Object System.Windows.Interop.WindowInteropHelper $win).Handle
    $script:me = $h
    # while the menu is shut clicks go through it, it never takes the keyboard, and it is left out of Alt + Tab
    [void][CherryGrade.Win]::SetWindowLong($h, -20, ([CherryGrade.Win]::GetWindowLong($h, -20) -bor 0x20 -bor 0x80 -bor 0x08000000))
})

$ui.Shut.Visibility = 'Collapsed'; $ui.Hint.Visibility = 'Collapsed'
$ui.Shut.Add_MouseLeftButtonUp({ param($from, $e) Press-Once $KeyMenu; $e.Handled = $true })
# while the menu is in front the keyboard is its own: P or Esc shuts it
$win.Add_PreviewKeyDown({ param($from, $e) if ($e.Key -eq 'P' -or $e.Key -eq 'Escape') { Press-Once $KeyMenu; $e.Handled = $true } })

$app = New-Object System.Windows.Application
$app.ShutdownMode = 'OnExplicitShutdown'
$win.Opacity = 0
$win.Show()

$slow = New-Object System.Windows.Threading.DispatcherTimer
$slow.Interval = [TimeSpan]::FromSeconds(1)
$slow.Add_Tick({
    try {
        $script:game = Get-Process -Name 'dirttown' -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($script:game) { $script:seen = $true; Find-Log; if ($script:game.MainWindowHandle -ne [IntPtr]::Zero) { Set-Place } }
        elseif ($script:seen -or ((Get-Date) - $script:began).TotalMinutes -gt 20) { $app.Shutdown() }
    }
    catch { }
})
$slow.Start()

$quick = New-Object System.Windows.Threading.DispatcherTimer
$quick.Interval = [TimeSpan]::FromMilliseconds(40)
$quick.Add_Tick({
    try {
        Read-Log
        Step-Click
        $front = [CherryGrade.Win]::GetForegroundWindow()
        $show = $script:wanted -and $script:game -and ((Get-Date) - $script:heard).TotalSeconds -lt 4 -and ($front -eq $script:game.MainWindowHandle -or $front -eq $script:me)
        $to = if ($show) { 1 } else { 0 }
        if ($win.Opacity -ne $to) { $win.Opacity = $to; if ($show) { $win.Topmost = $false; $win.Topmost = $true } }
        if ($show) { Get-Mouse; Show-Picture }
    }
    catch { if ($script:moans -lt 20) { $script:moans++; Write-Note "$($_.Exception.Message) (line $($_.InvocationInfo.ScriptLineNumber))" } }
})
$script:moans = 0
$quick.Start()
[void]$app.Run()
