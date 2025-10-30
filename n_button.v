`timescale 1ns / 1ns

module n_button (
    input wire clk,           // 时钟信号
    input wire reset_n,       // 复位信号  
    input wire up,            // 使用up信号作为键盘输入
    output reg n_key_pressed  // 'N'键按下脉冲
);

    reg up_sync, up_prev;
    reg up_stable;
    reg up_stable_prev;

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            // 复位所有信号
            up_sync <= 1'b1;
            up_prev <= 1'b1;
            up_stable <= 1'b1;
            up_stable_prev <= 1'b1;
            n_key_pressed <= 1'b0;
        end else begin
            // 同步输入信号
            up_prev <= up_sync;
            up_sync <= up;
            
            // 默认n_key_pressed为0（单周期脉冲）
            n_key_pressed <= 1'b0;
            
            // 检测下降沿（按下事件）
            up_stable_prev <= up_stable;
            up_stable <= up_sync;
            
            // 当信号从高电平变为低电平时，产生脉冲
            if (up_stable_prev && !up_stable) begin
                n_key_pressed <= 1'b1;
                $display("n_button: 检测到按键按下脉冲");
            end
        end
    end

endmodule