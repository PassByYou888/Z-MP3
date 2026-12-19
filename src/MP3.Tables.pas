{ ****************************************************************************** }
{ * MP3.Tables                                                             * }
{ * ------------------------------------------------------------------------ * }
{ * Constant tables shared by the MP3 decoder and encoder.                   * }
{ *                                                                          * }
{ * The content was extracted from the dr_mp3/minimp3 reference header that  * }
{ * miniaudio embeds; the numbers themselves are the ISO/IEC 11172-3 and     * }
{ * 13818-3 tables (Huffman codebooks, scalefactor band edges, synthesis     * }
{ * window, cube-root table). Keeping one copy means the encoder derives its * }
{ * codewords from exactly the tree the decoder walks.                       * }
{ ****************************************************************************** }

unit MP3.Tables;

{$I MP3.Define.inc}
{$POINTERMATH ON}  { Delphi does not index pointers implicitly. }

interface

{$I MP3.Tables.inc}

implementation

end.
