// Wrapper: ánh xạ SRAM2RW16x4 (bit_coin cần) -> SRAMLP2RW32x4 (SAED32 EDK có)
// - A[3:0] -> A[4:0] bằng cách nối 1'b0 vào bit cao (dùng 16/32 word)
// - SLEEPIN -> DS1/DS2 (deep sleep)
// - ACK: SRAMLP không có, tổng hợp lại từ SLEEPIN
module SRAM2RW16x4 (
  input        SLEEPIN, CE1, CE2, WEB1, WEB2, OEB1, OEB2, CSB1, CSB2,
  input  [3:0] A1, A2, I1, I2,
  output       ACK,
  output [3:0] O1, O2 );

  SRAMLP2RW32x4 u_mem (
    .A1({1'b0, A1}), .A2({1'b0, A2}),
    .CE1(CE1),   .CE2(CE2),
    .WEB1(WEB1), .WEB2(WEB2),
    .OEB1(OEB1), .OEB2(OEB2),
    .CSB1(CSB1), .CSB2(CSB2),
    .I1(I1),     .I2(I2),
    .O1(O1),     .O2(O2),
    .DS1(SLEEPIN), .DS2(SLEEPIN),
    .LS1(1'b0),    .LS2(1'b0),
    .SD(1'b0) );

  assign ACK = SLEEPIN;
endmodule
