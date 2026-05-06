module device_select(
    input [31:0] addr,       // Địa chỉ từ CPU
    output s0_sel_mem,      // Chọn RAM/ROM
    output s1_sel_uart,     // Chọn UART (Địa chỉ 0x80000004)
    output s2_sel_dht       // Chọn DHT11 (Địa chỉ 0x80000008)
);

    // UART: Kiểm tra chính xác địa chỉ 0x80000004
    assign s1_sel_uart = (addr == 32'h80000004);

    // DHT11: Kiểm tra chính xác địa chỉ 0x80000008
    assign s2_sel_dht  = (addr == 32'h80000008);

    // SỬA Ở ĐÂY: RAM sẽ nhận TẤT CẢ các địa chỉ không phải của UART và DHT11
    assign s0_sel_mem  = ~(s1_sel_uart | s2_sel_dht);

endmodule