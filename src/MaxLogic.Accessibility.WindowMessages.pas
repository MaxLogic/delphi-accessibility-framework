unit MaxLogic.Accessibility.WindowMessages;

interface

uses
  Winapi.Windows;

function GetObjectIdMatches(aLParam: LPARAM; aObjectId: DWORD): Boolean; inline;

implementation

function GetObjectIdMatches(aLParam: LPARAM; aObjectId: DWORD): Boolean; inline;
begin
  // WM_GETOBJECT object IDs occupy only the low 32 bits of LPARAM.
  Result := DWORD(aLParam) = aObjectId;
end;

end.
