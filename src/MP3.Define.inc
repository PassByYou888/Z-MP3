{ ****************************************************************************** }
{ * MP3.Define.inc                                                           * }
{ * ------------------------------------------------------------------------ * }
{ * Compiler directives shared by every unit of the standalone Z-Mp3 library.* }
{ * Self-contained: only the compiler and the RTL are assumed.               * }
{ ****************************************************************************** }

{$IFDEF FPC}
  {$MODE DELPHI}
  {$MODESWITCH AdvancedRecords}
  {$MODESWITCH NestedProcVars}
  {$MODESWITCH NestedComments}
  {$INLINE ON}
  {$PACKRECORDS C}
  {$IEEEERRORS OFF}
  {$CODEPAGE UTF8}
  {$PACKENUM 4}
{$ELSE}
  {$MINENUMSIZE 4}
{$ENDIF}

{ Long strings, short-circuit boolean evaluation, typed constants read-only,
  untyped pointers, extended syntax, no RTTI, and the DSP units are written to
  be bit exact with range/overflow checking off. }
{$H+}
{$B-}
{$J-}
{$T-}
{$X+}
{$M-}
{$R-}
{$Q-}
{$I-}