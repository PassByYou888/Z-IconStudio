program ziconstudio;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, Z.IconStudio.Form;
{$R *.res}

var
  IconStudioForm: TIconStudioForm;

begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'Z-IconStudio';
  Application.CreateForm(TIconStudioForm, IconStudioForm);
  Application.Run;
end.
