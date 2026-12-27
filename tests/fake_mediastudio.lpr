{ Test-only fake Z-MediaStudio recording its command line. }
program fake_mediastudio;
{$mode objfpc}{$H+}
uses SysUtils, Classes;
var L: TStringList; I: Integer; Log: string;
begin
  Log := GetEnvironmentVariable('ZICONSTUDIO_FAKE_MEDIA_LOG');
  if Log = '' then Log := ExtractFilePath(ParamStr(0)) + 'fake_mediastudio.log';
  L := TStringList.Create;
  try
    for I := 1 to ParamCount do L.Add(ParamStr(I));
    L.SaveToFile(Log);
  finally L.Free; end;
end.
