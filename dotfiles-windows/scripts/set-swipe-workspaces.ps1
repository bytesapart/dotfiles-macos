# set-swipe-workspaces.ps1 - make touchpad swipes cycle komorebi workspaces.
#
# Windows has no documented registry/API for Precision TouchPad *custom
# shortcut* gestures, so this drives Settings > Touchpad > Advanced gestures
# with UI Automation and records the same chords that whkd already binds:
#
#   Swipe left  -> Ctrl+Alt+Left  -> komorebic cycle-workspace previous
#   Swipe right -> Ctrl+Alt+Right -> komorebic cycle-workspace next
#
# Both three- and four-finger swipes are configured. whkd is paused while a
# chord is recorded (otherwise whkd consumes its own shortcut), then restarted.
# Safe to re-run. No keyboard/mouse input is required from the user.
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class SwipeKeys {
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, IntPtr e);
  static void Send(byte vk, byte scan) {
    const uint EXT = 0x0001, UP = 0x0002;
    keybd_event(0x11, 0x1D, 0, IntPtr.Zero);          // Ctrl
    keybd_event(0x12, 0x38, 0, IntPtr.Zero);          // Alt
    keybd_event(vk, scan, EXT, IntPtr.Zero);          // Arrow (extended key)
    System.Threading.Thread.Sleep(250);
    keybd_event(vk, scan, EXT | UP, IntPtr.Zero);
    keybd_event(0x12, 0x38, UP, IntPtr.Zero);
    keybd_event(0x11, 0x1D, UP, IntPtr.Zero);
  }
  public static void CtrlAltLeft()  { Send(0x25, 0x4B); }
  public static void CtrlAltRight() { Send(0x27, 0x4D); }
}
'@

function Get-SettingsWindow {
  $root = [System.Windows.Automation.AutomationElement]::RootElement
  $windows = $root.FindAll(
    [System.Windows.Automation.TreeScope]::Children,
    [System.Windows.Automation.Condition]::TrueCondition)
  foreach ($window in $windows) {
    if ($window.Current.ClassName -notmatch 'ApplicationFrameWindow') { continue }
    if ($window.Current.BoundingRectangle.Width -lt 100) { continue }
    $probe = Find-ByAutomationId $window 'SystemSettings_Input_Touch_Advanced_ThreeFingerLeft_ComboBox'
    if ($probe -or $window.Current.Name -match 'Settings|Touchpad') { return $window }
  }
  return $null
}

function Find-ByAutomationId($Scope, [string]$Id) {
  $condition = New-Object System.Windows.Automation.PropertyCondition(
    [System.Windows.Automation.AutomationElement]::AutomationIdProperty, $Id)
  return $Scope.FindFirst(
    [System.Windows.Automation.TreeScope]::Descendants, $condition)
}

function Find-ByNameAndType($Scope, [string]$Name, $ControlType) {
  $condition = New-Object System.Windows.Automation.AndCondition(
    (New-Object System.Windows.Automation.PropertyCondition(
      [System.Windows.Automation.AutomationElement]::NameProperty, $Name)),
    (New-Object System.Windows.Automation.PropertyCondition(
      [System.Windows.Automation.AutomationElement]::ControlTypeProperty, $ControlType)))
  return $Scope.FindFirst(
    [System.Windows.Automation.TreeScope]::Descendants, $condition)
}

function Set-SwipeShortcut([string]$Gesture, [string]$Direction) {
  $settings = Get-SettingsWindow
  if (-not $settings) { throw 'Settings window not found.' }

  $comboId = "SystemSettings_Input_Touch_Advanced_${Gesture}_ComboBox"
  $buttonId = "SystemSettings_Input_Touch_Advanced_${Gesture}_KeyRecorder_KeyRecorderRecordButton"
  $textId = "SystemSettings_Input_Touch_Advanced_${Gesture}_KeyRecorder_KeyRecorderTextBlock"
  $combo = Find-ByAutomationId $settings $comboId
  if (-not $combo) { throw "ComboBox not found: $comboId" }

  try {
    $combo.GetCurrentPattern(
      [System.Windows.Automation.ScrollItemPattern]::Pattern).ScrollIntoView()
  } catch { }
  Start-Sleep -Milliseconds 700

  $settings = Get-SettingsWindow
  $combo = Find-ByAutomationId $settings $comboId
  $combo.GetCurrentPattern(
    [System.Windows.Automation.ExpandCollapsePattern]::Pattern).Expand()
  Start-Sleep -Milliseconds 900

  $settings = Get-SettingsWindow
  $combo = Find-ByAutomationId $settings $comboId
  $itemCondition = New-Object System.Windows.Automation.PropertyCondition(
    [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
    [System.Windows.Automation.ControlType]::ListItem)
  $custom = $null
  foreach ($item in $combo.FindAll(
      [System.Windows.Automation.TreeScope]::Descendants, $itemCondition)) {
    if ($item.Current.Name -eq 'Custom shortcut') { $custom = $item; break }
  }
  if (-not $custom) { throw "Custom shortcut option not found for $Gesture." }
  $custom.GetCurrentPattern(
    [System.Windows.Automation.SelectionItemPattern]::Pattern).Select()
  Start-Sleep -Milliseconds 900

  $settings = Get-SettingsWindow
  $recordButton = Find-ByAutomationId $settings $buttonId
  if (-not $recordButton) { throw "Key recorder not found for $Gesture." }
  if ($recordButton.Current.Name -eq 'Stop recording') {
    $recordButton.GetCurrentPattern(
      [System.Windows.Automation.InvokePattern]::Pattern).Invoke()
    Start-Sleep -Milliseconds 700
    $settings = Get-SettingsWindow
    $recordButton = Find-ByAutomationId $settings $buttonId
  }
  if ($recordButton.Current.Name -ne 'Start recording') {
    throw "Unexpected recorder state for $Gesture`: $($recordButton.Current.Name)"
  }

  $recordButton.GetCurrentPattern(
    [System.Windows.Automation.InvokePattern]::Pattern).Invoke()
  Start-Sleep -Milliseconds 900
  if ($Direction -eq 'Left') { [SwipeKeys]::CtrlAltLeft() }
  else { [SwipeKeys]::CtrlAltRight() }
  Start-Sleep -Milliseconds 900

  $settings = Get-SettingsWindow
  $recordButton = Find-ByAutomationId $settings $buttonId
  if ($recordButton -and $recordButton.Current.Name -eq 'Stop recording') {
    $recordButton.GetCurrentPattern(
      [System.Windows.Automation.InvokePattern]::Pattern).Invoke()
    Start-Sleep -Milliseconds 700
  }

  $settings = Get-SettingsWindow
  $recorded = Find-ByAutomationId $settings $textId
  $expected = "Ctrl + Alt + $Direction"
  if (-not $recorded -or $recorded.Current.Name -ne $expected) {
    $actual = if ($recorded) { $recorded.Current.Name } else { '<not rendered>' }
    throw "Verification failed for $Gesture`: expected '$expected', got '$actual'."
  }
  Write-Host "$Gesture = $expected"
}

$whkd = 'C:\Program Files\whkd\bin\whkd.exe'
$whkdStopped = $false
try {
  Stop-Process -Name whkd -Force -ErrorAction SilentlyContinue
  $whkdStopped = $true
  Start-Sleep -Milliseconds 700

  Start-Process 'ms-settings:devices-touchpad'
  $settings = $null
  for ($attempt = 0; $attempt -lt 10 -and -not $settings; $attempt++) {
    Start-Sleep -Seconds 2
    $settings = Get-SettingsWindow
  }
  if (-not $settings) { throw 'Settings window did not open.' }

  $advanced = Find-ByNameAndType $settings 'Advanced gestures' `
    ([System.Windows.Automation.ControlType]::Button)
  if ($advanced) {
    $advanced.GetCurrentPattern(
      [System.Windows.Automation.InvokePattern]::Pattern).Invoke()
    Start-Sleep -Seconds 3
  }

  Set-SwipeShortcut 'ThreeFingerLeft' 'Left'
  Set-SwipeShortcut 'ThreeFingerRight' 'Right'
  Set-SwipeShortcut 'FourFingerLeft' 'Left'
  Set-SwipeShortcut 'FourFingerRight' 'Right'

  $settings = Get-SettingsWindow
  $stopCondition = New-Object System.Windows.Automation.PropertyCondition(
    [System.Windows.Automation.AutomationElement]::NameProperty, 'Stop recording')
  $remaining = $settings.FindAll(
    [System.Windows.Automation.TreeScope]::Descendants, $stopCondition).Count
  if ($remaining -ne 0) { throw "$remaining key recorder(s) are still active." }
  Write-Host 'All swipe shortcuts recorded; no recorder is still active.'
} finally {
  if ($whkdStopped -and (Test-Path $whkd)) {
    if (-not (Get-Process whkd -ErrorAction SilentlyContinue)) {
      Start-Process $whkd -WindowStyle Hidden
    }
    Write-Host 'whkd restarted.'
  }
}
