 `timescale 1ns/1ps
module tb;
 reg clk=0, resetn=0;
 always #5 clk=~clk;
 wire trap, valid;
 wire [31:0] addr, data;
 wire [3:0] strb;
 reg [31:0] ram [0:65535];
 integer cycles=0, i, stalls, fd;
 wire ready = valid && (!stalls || cycles%5==1 || cycles%5==4);
 picorv32 dut(.clk(clk),.resetn(resetn),.trap(trap),.mem_valid(valid),
  .mem_ready(ready),.mem_addr(addr),.mem_wdata(data),.mem_wstrb(strb),
  .mem_rdata(ram[addr[17:2]]),.irq(0),.pcpi_wr(1'b0),.pcpi_rd(0),
  .pcpi_wait(1'b0),.pcpi_ready(1'b0));
 initial begin
  stalls=$test$plusargs("stalls");
  $readmemh("suite.hex",ram);
  repeat(6) @(negedge clk);
  resetn=1;
 end
 always @(posedge clk) if(resetn) begin
  cycles<=cycles+1;
  if(trap || cycles>500000) $fatal(1,"trap or timeout after %0d cycles",cycles);
  if(ready && |strb) begin
   if(addr==32'h10000000) $write("%c",data[7:0]);
   else if(addr==32'h20000000 && data==1) begin
    $display("PASS cycles=%0d instret=%0d",cycles,dut.count_instr);
    $finish;
   end else if(addr<262144) begin
    for(i=0;i<4;i=i+1)
     if(strb[i]) ram[addr[17:2]][8*i+:8]<=data[8*i+:8];
   end else $fatal(1,"Invalid store");
  end
 end
endmodule
