`timescale 1ns/1ns
module tb;
   reg clk=0; always #4 clk=!clk;
   reg [15:0] gates_leds = 0; reg grad_fault_n_i = 1;
   // --- logic copied verbatim from patched marga.sv ---
   wire 				      grad_en = gates_leds[3];
   reg [1:0] 				      grad_fault_sync = 2'b11;
   reg [3:0] 				      grad_fault_cnt = 0;
   reg 					      grad_fault = 0, grad_fault_latched = 0;
   always @(posedge clk) begin
      grad_fault_sync <= {grad_fault_sync[0], grad_fault_n_i};
      if (grad_fault_sync[1]) begin
	 grad_fault_cnt <= 0;
	 grad_fault <= 0;
      end else if (grad_fault_cnt == 4'hf) grad_fault <= 1;
      else grad_fault_cnt <= grad_fault_cnt + 1;
      if (grad_fault) grad_fault_latched <= 1;
      else if (!grad_en) grad_fault_latched <= 0;
   end
   wire grad_shdn_n_o = grad_en & !grad_fault & !grad_fault_latched;
   // ---
   integer errs=0;
   task chk(input exp, input [8*40-1:0] what); begin
      if (grad_shdn_n_o !== exp) begin $display("FAIL %0s: shdn_n=%b", what, grad_shdn_n_o); errs=errs+1; end
      else $display("ok   %0s: shdn_n=%b", what, grad_shdn_n_o); end endtask
   initial begin
      #100 chk(0,"idle, en=0");
      gates_leds[3]=1; #20 chk(1,"en=1, no fault");
      grad_fault_n_i=0; #40 grad_fault_n_i=1; #200 chk(1,"40 ns glitch ignored");
      grad_fault_n_i=0; #300 chk(0,"fault held 300 ns -> off");
      grad_fault_n_i=1; #200 chk(0,"fault gone, still latched off");
      gates_leds[3]=0; #50 chk(0,"en=0 re-arms");
      gates_leds[3]=1; #20 chk(1,"en=1 again -> on");
      gates_leds[3]=0; grad_fault_n_i=0; #300 gates_leds[3]=1; #20 chk(0,"fault present at enable -> stays off");
      $display(errs ? "SOME TESTS FAILED" : "ALL PASSED"); $finish;
   end
endmodule
