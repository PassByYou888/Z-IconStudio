{ Test-only fake PaintFE editor implementing the host-return protocol. }
program fake_paintfe;
{$mode objfpc}{$H+}
uses SysUtils, Classes;
function ArgValue(const Name, Def: string): string;
var I: Integer; S: string;
begin
  Result := Def;
  for I := 1 to ParamCount do begin
    S := ParamStr(I);
    if S = '--' + Name + '=' then Exit(Def);
    if S = '--' + Name then begin
      if I < ParamCount then Exit(ParamStr(I + 1)) else Exit(Def);
    end;
    if Copy(S, 1, Length(Name) + 3) = '--' + Name + '=' then
      Exit(Copy(S, Length(Name) + 4, MaxInt));
  end;
end;
const
  Png1x1: array[0..69] of Byte = (
    $89,$50,$4E,$47,$0D,$0A,$1A,$0A,$00,$00,$00,$0D,$49,$48,$44,$52,
    $00,$00,$00,$01,$00,$00,$00,$01,$08,$06,$00,$00,$00,$01,$15,$C4,
    $89,$00,$00,$00,$0D,$49,$44,$41,$54,$78,$9C,$63,$F8,$CF,$C0,$F0,
    $1F,$00,$05,$00,$01,$FF,$89,$99,$3D,$1D,$00,$00,$00,$00,$49,$45,
    $4E,$44,$AE,$42,$60,$82);
var
  Inp, Outp, Meta, Fmt, Status, Msg: string;
  L: TStringList; F: TFileStream; Cancel: Boolean;
begin
  Inp := ArgValue('input', ParamStr(1));
  Outp := ArgValue('return-output', '');
  Meta := ArgValue('return-meta', '');
  if Meta = '' then Meta := Outp + '.meta.json';
  Fmt := ArgValue('return-format', 'png');
  Cancel := GetEnvironmentVariable('FAKE_PAINTFE_CANCEL') = '1';
  Msg := '';
  if Cancel then
  begin
    Status := 'cancelled';
    Msg := 'fake cancel requested';
  end
  else
  begin
    if (Outp = '') or (Inp = '') then Halt(2);
    if Outp = Inp then Halt(3);
    ForceDirectories(ExtractFileDir(ExpandFileName(Outp)));
    F := TFileStream.Create(Outp, fmCreate);
    try F.WriteBuffer(Png1x1[0], Length(Png1x1)); finally F.Free; end;
    Status := 'ok';
  end;
  L := TStringList.Create;
  try
    L.Add('{"version":1,"status":"' + Status + '","output":"' +
      StringReplace(Outp, '\', '\\', [rfReplaceAll]) + '","source":"' +
      StringReplace(Inp, '\', '\\', [rfReplaceAll]) + '","format":"' + Fmt +
      '","width":1,"height":1,"bytes":70,"message":"' + Msg + '","unix_ms":0}');
    ForceDirectories(ExtractFileDir(ExpandFileName(Meta)));
    L.SaveToFile(Meta);
  finally
    L.Free;
  end;
end.
