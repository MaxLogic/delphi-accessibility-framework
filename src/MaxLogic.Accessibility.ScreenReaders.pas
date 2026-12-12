unit MaxLogic.Accessibility.ScreenReaders;

interface

type
  TAccessibilityScreenReaderSignal = (
    srsSystemScreenReaderParameter,
    srsUiaClientListener
  );
  TAccessibilityScreenReaderSignals = set of TAccessibilityScreenReaderSignal;

  TAccessibilityScreenReaderDetection = record
  private
    fSignals: TAccessibilityScreenReaderSignals;
    fSystemScreenReaderParameter: Boolean;
    fSystemScreenReaderQuerySucceeded: Boolean;
    fUiaClientsListening: Boolean;
    function GetLikelyActive: Boolean;
  public
    property LikelyActive: Boolean read GetLikelyActive;
    property Signals: TAccessibilityScreenReaderSignals read fSignals;
    property SystemScreenReaderParameter: Boolean read fSystemScreenReaderParameter;
    property SystemScreenReaderQuerySucceeded: Boolean read fSystemScreenReaderQuerySucceeded;
    property UiaClientsListening: Boolean read fUiaClientsListening;
  end;

  IAccessibilityScreenReaderProbe = interface
    ['{8ACF64F7-576E-42BF-A926-8B1606931664}']
    function TryGetSystemScreenReaderParameter(out aEnabled: Boolean): Boolean;
    function UiaClientsAreListening: Boolean;
  end;

  TAccessibilityScreenReaderDetector = record
  public
    class function Detect: TAccessibilityScreenReaderDetection; overload; static;
    class function Detect(const aProbe: IAccessibilityScreenReaderProbe): TAccessibilityScreenReaderDetection; overload; static;
    class function IsLikelyActive: Boolean; static;
  end;

implementation

uses
  System.SysUtils,
  Winapi.Windows,
  MaxLogic.Accessibility.UIAutomationCore;

function TryQuerySystemScreenReaderParameter(out aEnabled: Boolean): Boolean;
var
  lEnabled: BOOL;
begin
  lEnabled := BOOL(False);
  Result := SystemParametersInfo(SPI_GETSCREENREADER, 0, @lEnabled, 0);
  aEnabled := Result and (lEnabled <> BOOL(False));
end;

function TAccessibilityScreenReaderDetection.GetLikelyActive: Boolean;
begin
  Result := fSignals <> [];
end;

function BuildScreenReaderDetection(aQuerySucceeded: Boolean; aSystemEnabled: Boolean;
  aUiaClientsListening: Boolean): TAccessibilityScreenReaderDetection;
begin
  Result := Default(TAccessibilityScreenReaderDetection);
  Result.fSystemScreenReaderQuerySucceeded := aQuerySucceeded;
  if aQuerySucceeded then
  begin
    Result.fSystemScreenReaderParameter := aSystemEnabled;
    if aSystemEnabled then
    begin
      Include(Result.fSignals, srsSystemScreenReaderParameter);
    end;
  end;

  Result.fUiaClientsListening := aUiaClientsListening;
  if aUiaClientsListening then
  begin
    Include(Result.fSignals, srsUiaClientListener);
  end;
end;

class function TAccessibilityScreenReaderDetector.Detect: TAccessibilityScreenReaderDetection;
var
  lQuerySucceeded: Boolean;
  lSystemEnabled: Boolean;
begin
  lSystemEnabled := False;
  lQuerySucceeded := TryQuerySystemScreenReaderParameter(lSystemEnabled);
  Result := BuildScreenReaderDetection(lQuerySucceeded, lSystemEnabled,
    MaxLogic.Accessibility.UIAutomationCore.UiaClientsAreListening <> BOOL(False));
end;

class function TAccessibilityScreenReaderDetector.Detect(
  const aProbe: IAccessibilityScreenReaderProbe): TAccessibilityScreenReaderDetection;
var
  lQuerySucceeded: Boolean;
  lSystemEnabled: Boolean;
begin
  if aProbe = nil then
  begin
    raise EArgumentException.Create('Screen-reader probe is required.');
  end;

  lSystemEnabled := False;
  lQuerySucceeded := aProbe.TryGetSystemScreenReaderParameter(lSystemEnabled);
  Result := BuildScreenReaderDetection(lQuerySucceeded, lSystemEnabled, aProbe.UiaClientsAreListening);
end;

class function TAccessibilityScreenReaderDetector.IsLikelyActive: Boolean;
var
  lSystemEnabled: Boolean;
begin
  if TryQuerySystemScreenReaderParameter(lSystemEnabled) and lSystemEnabled then
  begin
    Exit(True);
  end;
  Result := MaxLogic.Accessibility.UIAutomationCore.UiaClientsAreListening <> BOOL(False);
end;

end.
