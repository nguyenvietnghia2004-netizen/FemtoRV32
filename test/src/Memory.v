module Memory (
    input clk,
    input [31:0] addr,
    input [31:0] wdata,
    input [3:0] wstrb,      // Chính là mem_wmask từ CPU
    output reg [31:0] rdata
);
    reg [31:0] MEM [0:1023];

    initial begin
        $readmemh("firmware.hex", MEM);
    end

    always @(posedge clk) begin
        rdata <= MEM[addr[11:2]];
        if (wstrb[0]) MEM[addr[11:2]][7:0]   <= wdata[7:0];
        if (wstrb[1]) MEM[addr[11:2]][15:8]  <= wdata[15:8];
        if (wstrb[2]) MEM[addr[11:2]][23:16] <= wdata[23:16];
        if (wstrb[3]) MEM[addr[11:2]][31:24] <= wdata[31:24];
    end
endmodule