// Testbench lay hoat do chuyen mach cho bit_slice, do bien soan giao trinh viet.
//   +BAN=<0..100> : phan tram so chu ky co data_valid = 1
// Ghi SAIF ra file ra.saif trong thu muc dang chay.
`timescale 1ns/1ps
module tb;
  reg hclk=0, lclk=0, reset=0, sin=0, data_valid=0;
  wire sout, memory_ack; wire [1:0] ack; integer ban, seed; integer nt=0; reg s0=0;
  always #0.5 hclk = ~hclk;
  initial begin #0.2; forever #0.5 lclk = ~lclk; end
  bit_slice dut (.hclk(hclk), .lclk(lclk), .reset(reset), .sin(sin), .data_valid(data_valid),
    .memory_sleep(1'b0), .shut_down_signals(2'b0), .isolation_signals(2'b0), .retention_signals(2'b0),
    .scan_enable(1'b0), .sipo_scan_in(1'b0), .piso_scan_in(1'b0), .hv_scan_in(1'b0), .lv_scan_in(1'b0),
    .sout(sout), .memory_ack(memory_ack), .PG_ack_signals(ack));
  always @(negedge lclk) begin
    data_valid <= ($unsigned($random(seed)) % 100) < ban;
    sin <= $random(seed);
  end
  always @(posedge lclk) begin if (sout !== s0) nt = nt+1; s0 = sout; end
  initial begin
    seed = 7;
    if (!$value$plusargs("BAN=%d", ban)) ban = 100;
    #20 reset = 1; #200;
    $set_gate_level_monitoring("on"); $set_toggle_region(dut); $toggle_start;
    nt = 0; #10000; $toggle_stop; $toggle_report("ra.saif", 1.0e-12, "tb.dut");
    $display("DN| ban=%0d sout doi muc %0d lan trong 10000 ns, sout=%b", ban, nt, sout); $finish;
  end
endmodule
