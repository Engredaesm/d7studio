{**********************************************************}
{                                                          }
{     D7 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{                                                          }
{**********************************************************}

unit SdHash;

{ D7 Studio - strings as numbers: a string's hash (TextHash) and a table that gives equal strings equal
  numbers, in the order they first came (TInterner). The comparison of texts numbers its lines and words
  with it, the history names a file's folder by the hash of its name, the units' graph tells a changed
  text by it, the profiler numbers its routines, places, stacks and addresses. }

interface

type
  TInterner = class
  private
    FKeys: array of string;
    FCount: Integer;
    FTable: array of Integer;     // a slot holds a key's number + 1; 0 an empty slot
    FMask: Integer;
    procedure Grow;
  public
    constructor Create(Capacity: Integer);
    { S's number: the one it got before, else the next one (Count before the call) }
    function Id(const S: string): Integer;
    { S's number, -1 when it has none }
    function Find(const S: string): Integer;
    property Count: Integer read FCount;
  end;

{ a string as a number (FNV-1a) }
function TextHash(const S: string): Cardinal;

implementation

function TextHash(const S: string): Cardinal;
var
  I: Integer;
begin
  Result := 2166136261;
  for I := 1 to Length(S) do
    Result := (Result xor Ord(S[I])) * 16777619;
end;

constructor TInterner.Create(Capacity: Integer);
var
  Size: Integer;
begin
  inherited Create;
  Size := 64;
  while Size < Capacity * 2 do Size := Size * 2;
  SetLength(FTable, Size);
  FMask := Size - 1;
  SetLength(FKeys, Capacity + 16);
end;

procedure TInterner.Grow;
var
  I, Slot: Integer;
begin
  SetLength(FTable, 0);
  SetLength(FTable, (FMask + 1) * 2);
  FMask := (FMask + 1) * 2 - 1;
  for I := 0 to FCount - 1 do
  begin
    Slot := Integer(TextHash(FKeys[I]) and Cardinal(FMask));
    while FTable[Slot] <> 0 do Slot := (Slot + 1) and FMask;
    FTable[Slot] := I + 1;
  end;
end;

function TInterner.Find(const S: string): Integer;
var
  Slot: Integer;
begin
  Slot := Integer(TextHash(S) and Cardinal(FMask));
  while FTable[Slot] <> 0 do
  begin
    if FKeys[FTable[Slot] - 1] = S then
    begin
      Result := FTable[Slot] - 1;
      Exit;
    end;
    Slot := (Slot + 1) and FMask;
  end;
  Result := -1;
end;

function TInterner.Id(const S: string): Integer;
var
  Slot: Integer;
begin
  Slot := Integer(TextHash(S) and Cardinal(FMask));
  while FTable[Slot] <> 0 do
  begin
    if FKeys[FTable[Slot] - 1] = S then
    begin
      Result := FTable[Slot] - 1;
      Exit;
    end;
    Slot := (Slot + 1) and FMask;
  end;
  if FCount = Length(FKeys) then SetLength(FKeys, FCount * 2 + 16);
  FKeys[FCount] := S;
  FTable[Slot] := FCount + 1;
  Result := FCount;
  Inc(FCount);
  if FCount * 2 > FMask then Grow;
end;

end.
