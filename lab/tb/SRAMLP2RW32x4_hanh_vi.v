// Mo hinh hanh vi do bien soan giao trinh viet, chi de mo phong lay hoat do.
// Hai cong doc ghi dong bo, tich cuc muc thap o CSB/WEB/OEB. Khong mo hinh do tre.
`timescale 1ns/1ps
module SRAMLP2RW32x4 (input [4:0] A1, A2, input CE1, CE2, WEB1, WEB2, OEB1, OEB2, CSB1, CSB2,
  input [3:0] I1, I2, input DS1, DS2, LS1, LS2, SD, output [3:0] O1, O2);
  reg [3:0] mem [0:31]; reg [3:0] q1, q2; integer i;
  initial begin for (i=0;i<32;i=i+1) mem[i]=0; q1=0; q2=0; end
  always @(posedge CE1) if (!CSB1 && !DS1) begin if (!WEB1) mem[A1] <= I1; else q1 <= mem[A1]; end
  always @(posedge CE2) if (!CSB2 && !DS2) begin if (!WEB2) mem[A2] <= I2; else q2 <= mem[A2]; end
  assign O1 = OEB1 ? 4'bz : q1;
  assign O2 = OEB2 ? 4'bz : q2;
endmodule
