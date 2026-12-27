program ziconstudio;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, Z.IconStudio.Form;

begin
  Application.Initialize;
  Application.Title := 'Z-IconStudio';
  Application.CreateForm(TIconStudioForm, IconStudioForm);
  Application.Run;
end.
