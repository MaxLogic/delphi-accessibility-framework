unit MaxLogic.Accessibility.Text;

interface

type
  TAccessibilityText = record
  public
    class function Clean(const aText: string): string; static;
    class function IsIconFontOnly(const aText: string): Boolean; static;
    class function RemoveLeadingDuplicate(const aText: string; const aDuplicate: string): string; static;
    class procedure SplitHint(const aHint: string; out aName: string; out aHelpText: string); static;
  end;

implementation

uses
  System.SysUtils;

function TextStartsWithIgnoreCase(const aText: string; aStartIndex: Integer; const aPrefix: string): Boolean;
var
  i: Integer;
  lPrefixChar: Word;
  lPrefixLength: Integer;
  lPrefixPtr: PChar;
  lTextChar: Word;
  lTextPtr: PChar;
begin
  lPrefixLength := Length(aPrefix);
  if lPrefixLength = 0 then
  begin
    Exit(True);
  end;

  if (aStartIndex < 1) or (aStartIndex + lPrefixLength - 1 > Length(aText)) then
  begin
    Exit(False);
  end;

  lTextPtr := PChar(aText) + (aStartIndex - 1);
  lPrefixPtr := PChar(aPrefix);
  for i := 0 to Pred(lPrefixLength) do
  begin
    lTextChar := Ord(lTextPtr[i]);
    lPrefixChar := Ord(lPrefixPtr[i]);
    if lTextChar = lPrefixChar then
    begin
      Continue;
    end;

    if (lTextChar >= Ord('a')) and (lTextChar <= Ord('z')) then
    begin
      Dec(lTextChar, 32);
    end;
    if (lPrefixChar >= Ord('a')) and (lPrefixChar <= Ord('z')) then
    begin
      Dec(lPrefixChar, 32);
    end;
    if lTextChar <> lPrefixChar then
    begin
      Exit(False);
    end;
  end;

  Result := True;
end;

function CleanSlice(aPtr: PChar; aLength: Integer; const aOriginal: string; aIsWholeOriginal: Boolean): string;
const
  cStackBufferChars = 256;
var
  i: Integer;
  lEnd: Integer;
  lFirstAmp: Integer;
  lHeapBuffer: TArray<Char>;
  lOutEnd: Integer;
  lOutPtr: PChar;
  lOutStart: Integer;
  lStackBuffer: array[0..cStackBufferChars - 1] of Char;
  lStart: Integer;
  lTrimmedLen: Integer;
  lWriteCount: Integer;
begin
  if aLength <= 0 then
  begin
    Exit('');
  end;

  lStart := 0;
  lEnd := aLength - 1;
  while (lStart <= lEnd) and (aPtr[lStart] <= ' ') do
  begin
    Inc(lStart);
  end;
  while (lEnd >= lStart) and (aPtr[lEnd] <= ' ') do
  begin
    Dec(lEnd);
  end;

  if lStart > lEnd then
  begin
    Exit('');
  end;

  lFirstAmp := -1;
  for i := lStart to lEnd do
  begin
    if aPtr[i] = '&' then
    begin
      lFirstAmp := i;
      Break;
    end;
  end;

  if lFirstAmp < 0 then
  begin
    if aIsWholeOriginal and (lStart = 0) and (lEnd = aLength - 1) then
    begin
      Exit(aOriginal);
    end;
    SetString(Result, aPtr + lStart, lEnd - lStart + 1);
    Exit;
  end;

  lTrimmedLen := lEnd - lStart + 1;
  if lTrimmedLen <= cStackBufferChars then
  begin
    lOutPtr := @lStackBuffer[0];
  end else begin
    SetLength(lHeapBuffer, lTrimmedLen);
    lOutPtr := @lHeapBuffer[0];
  end;

  lWriteCount := lFirstAmp - lStart;
  if lWriteCount > 0 then
  begin
    Move(aPtr[lStart], lOutPtr^, lWriteCount * SizeOf(Char));
  end;

  i := lFirstAmp;
  while i <= lEnd do
  begin
    if aPtr[i] = '&' then
    begin
      if (i < lEnd) and (aPtr[i + 1] = '&') then
      begin
        lOutPtr[lWriteCount] := '&';
        Inc(lWriteCount);
        Inc(i, 2);
      end else begin
        Inc(i);
      end;
    end else begin
      lOutPtr[lWriteCount] := aPtr[i];
      Inc(lWriteCount);
      Inc(i);
    end;
  end;

  lOutStart := 0;
  lOutEnd := lWriteCount - 1;
  while (lOutStart <= lOutEnd) and (lOutPtr[lOutStart] <= ' ') do
  begin
    Inc(lOutStart);
  end;
  while (lOutEnd >= lOutStart) and (lOutPtr[lOutEnd] <= ' ') do
  begin
    Dec(lOutEnd);
  end;

  if lOutStart > lOutEnd then
  begin
    Exit('');
  end;
  SetString(Result, lOutPtr + lOutStart, lOutEnd - lOutStart + 1);
end;

class function TAccessibilityText.Clean(const aText: string): string;
begin
  if aText = '' then
  begin
    Exit('');
  end;
  Result := CleanSlice(PChar(aText), Length(aText), aText, True);
end;

class function TAccessibilityText.IsIconFontOnly(const aText: string): Boolean;
var
  lCh: Char;
  lEnd: PChar;
  lHasGlyph: Boolean;
  lPtr: PChar;
begin
  if aText = '' then
  begin
    Exit(False);
  end;

  lHasGlyph := False;
  lPtr := PChar(aText);
  lEnd := lPtr + Length(aText);
  while lPtr < lEnd do
  begin
    lCh := lPtr^;
    if lCh > ' ' then
    begin
      if Word(Ord(lCh) - $E000) > ($F8FF - $E000) then
      begin
        Exit(False);
      end;
      lHasGlyph := True;
    end;
    Inc(lPtr);
  end;

  Result := lHasGlyph;
end;

class function TAccessibilityText.RemoveLeadingDuplicate(const aText: string; const aDuplicate: string): string;
var
  lCh: Char;
  lDuplicateLength: Integer;
  lEndIndex: Integer;
  lPtr: PChar;
  lStartIndex: Integer;
  lTextLength: Integer;
begin
  if aText = '' then
  begin
    Exit('');
  end;

  lTextLength := Length(aText);
  lPtr := PChar(aText);

  lStartIndex := 1;
  while (lStartIndex <= lTextLength) and (lPtr[lStartIndex - 1] <= ' ') do
  begin
    Inc(lStartIndex);
  end;

  lEndIndex := lTextLength;
  while (lEndIndex >= lStartIndex) and (lPtr[lEndIndex - 1] <= ' ') do
  begin
    Dec(lEndIndex);
  end;

  if lEndIndex < lStartIndex then
  begin
    Exit('');
  end;

  lDuplicateLength := Length(aDuplicate);
  if (lDuplicateLength = 0) or (lEndIndex - lStartIndex + 1 < lDuplicateLength) or
    not TextStartsWithIgnoreCase(aText, lStartIndex, aDuplicate) then
  begin
    if (lStartIndex = 1) and (lEndIndex = lTextLength) then
    begin
      Exit(aText);
    end;
    Result := Copy(aText, lStartIndex, lEndIndex - lStartIndex + 1);
    Exit;
  end;

  Inc(lStartIndex, lDuplicateLength);
  while (lStartIndex <= lEndIndex) and (lPtr[lStartIndex - 1] <= ' ') do
  begin
    Inc(lStartIndex);
  end;

  while lStartIndex <= lEndIndex do
  begin
    lCh := lPtr[lStartIndex - 1];
    case lCh of
      '.', ',', ';', ':', '|', '-':
        begin
          Inc(lStartIndex);
          while (lStartIndex <= lEndIndex) and (lPtr[lStartIndex - 1] <= ' ') do
          begin
            Inc(lStartIndex);
          end;
        end;
    else
      Break;
    end;
  end;

  if lEndIndex < lStartIndex then
  begin
    Exit('');
  end;

  Result := Copy(aText, lStartIndex, lEndIndex - lStartIndex + 1);
end;

class procedure TAccessibilityText.SplitHint(const aHint: string; out aName: string; out aHelpText: string);
var
  i: Integer;
  lDelimiter: Integer;
  lLen: Integer;
  lPtr: PChar;
begin
  // Scanner fallback semantics: a hint without "|" supplies both name and help text.
  lLen := Length(aHint);
  if lLen = 0 then
  begin
    aName := '';
    aHelpText := '';
    Exit;
  end;

  lPtr := PChar(aHint);
  lDelimiter := -1;
  for i := 0 to lLen - 1 do
  begin
    if lPtr[i] = '|' then
    begin
      lDelimiter := i;
      Break;
    end;
  end;

  if lDelimiter >= 0 then
  begin
    aName := CleanSlice(lPtr, lDelimiter, aHint, False);
    aHelpText := CleanSlice(lPtr + lDelimiter + 1, lLen - lDelimiter - 1, aHint, False);
  end else begin
    aName := CleanSlice(lPtr, lLen, aHint, True);
    aHelpText := aName;
  end;
end;

end.
