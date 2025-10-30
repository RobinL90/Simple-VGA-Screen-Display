`timescale 1ns / 1ns

module vga_pic(
    input wire vga_clk,           // VGA working clock, 25MHz
    input wire sys_rst_n,         // Reset signal. Low level is effective
    input wire [9:0] pix_x,       // X coordinate of current pixel (0-639)
    input wire [9:0] pix_y,       // Y coordinate of current pixel (0-479)
    input wire up,
    input wire down,
    input wire left,
    input wire right,
    output reg [15:0] pix_data    // Color information
);

    ////
    //\* Parameter and Internal Signal \//
    ////
    // parameter define
    parameter H_VALID = 10'd640,   // Maximum x value
              V_VALID = 10'd480;   // Maximum y value
                    
    parameter CLLBAR = 3'd0,       // State codes
              MUST   = 3'd1,
              END    = 3'd2;

    parameter RED    = 16'hF800,    // RED
              ORANGE = 16'hFC00,    // Orange
              YELLOW = 16'hFFE0,    // Yellow
              GREEN  = 16'h07E0,    // Green
              CYAN   = 16'h07FF,    // Cyan
              BLUE   = 16'h001F,    // Blue
              PURPPLE= 16'hF81F,    // Purple
              BLACK  = 16'h0000,    // Black
              WHITE  = 16'hFFFF,    // White
              GRAY   = 16'hD69A;    // Grey

    // Letter parameters optimized for 640x480 display
    parameter LETTER_WIDTH = 80,       // Width of each letter
              LETTER_HEIGHT = 120,     // Height of each letter
              LETTER_SPACING = 20,     // Spacing between letters
              STROKE_WIDTH = 15;       // Stroke width of letters
    
    // Calculate total width of "MUST" & "END" (4 letters + 3 spacings, 3 letters + 2 spacings)
    parameter TOTAL_LETTERS_WIDTH_MUST = (4 * LETTER_WIDTH) + (3 * LETTER_SPACING),
              TOTAL_LETTERS_WIDTH_END = (3 * LETTER_WIDTH) + (2 * LETTER_SPACING);
    
    // Calculate starting position to center the text on 640x480 display
    parameter START_X_MUST = (H_VALID - TOTAL_LETTERS_WIDTH_MUST) / 2,  // Center horizontally: (640-380)/2=130
              START_X_END = (H_VALID - TOTAL_LETTERS_WIDTH_END) / 2,    // Center horizontally: (640-280)/2=180
              START_Y = (V_VALID - LETTER_HEIGHT) / 2;                  // Center vertically: (480-120)/2=180
    
    // Background color
    parameter BACKGROUND_COLOR = BLACK;
     
    // Define letter positions of MUST
    parameter M_POS_X = START_X_MUST,
              U_POS_X = START_X_MUST + (LETTER_WIDTH + LETTER_SPACING),
              S_POS_X = START_X_MUST + 2*(LETTER_WIDTH + LETTER_SPACING),
              T_POS_X = START_X_MUST + 3*(LETTER_WIDTH + LETTER_SPACING);
     
    // Define letter positions for "END"
    parameter E_POS_X = START_X_END,
              N_POS_X = START_X_END + 1*(LETTER_WIDTH + LETTER_SPACING),
              D_POS_X = START_X_END + 2*(LETTER_WIDTH + LETTER_SPACING);
     
    reg [2:0] st_next;
    reg [2:0] st_cur;
    wire in_M;
    wire in_U;
    wire in_S;
    wire in_T;
    wire in_E;
    wire in_N;
    wire in_D;
    wire n_key_pressed;
     
    always @(posedge vga_clk or negedge sys_rst_n) begin
        if(!sys_rst_n) begin
            st_cur <= 3'b0;
        end
        else begin
            st_cur <= st_next;
        end
    end
     
    // Letter M - Two vertical strokes with diagonal connections
    assign in_M = (pix_y >= START_Y) && (pix_y < START_Y + LETTER_HEIGHT) &&
                  (pix_x >= M_POS_X) && (pix_x < M_POS_X + LETTER_WIDTH) &&
                  (
                    // Left vertical stroke
                    (pix_x >= M_POS_X) && (pix_x < M_POS_X + STROKE_WIDTH) ||
                    // Right vertical stroke
                    (pix_x >= M_POS_X + LETTER_WIDTH - STROKE_WIDTH) && (pix_x < M_POS_X + LETTER_WIDTH) ||
                    // Left diagonal (from top-left to center)
                    (pix_x - M_POS_X >= ((pix_y - START_Y) * LETTER_WIDTH) / (2 * LETTER_HEIGHT)) &&
                    (pix_x - M_POS_X <= ((pix_y - START_Y) * LETTER_WIDTH) / (2 * LETTER_HEIGHT) + STROKE_WIDTH) &&
                    (pix_x >= M_POS_X + STROKE_WIDTH) && (pix_x < M_POS_X + LETTER_WIDTH/2) ||
                    // Right diagonal (from top-right to center)
                    (M_POS_X + LETTER_WIDTH - pix_x >= ((pix_y - START_Y) * LETTER_WIDTH) / (2 * LETTER_HEIGHT)) &&
                    (M_POS_X + LETTER_WIDTH - pix_x <= ((pix_y - START_Y) * LETTER_WIDTH) / (2 * LETTER_HEIGHT) + STROKE_WIDTH) &&
                    (pix_x >= M_POS_X + LETTER_WIDTH/2) && (pix_x < M_POS_X + LETTER_WIDTH - STROKE_WIDTH)
                  );

    // Letter U - U-shaped letter
    assign in_U = (pix_y >= START_Y) && (pix_y < START_Y + LETTER_HEIGHT) &&
                  (pix_x >= U_POS_X) && (pix_x < U_POS_X + LETTER_WIDTH) &&
                  (
                    // Left vertical stroke
                    (pix_x >= U_POS_X) && (pix_x < U_POS_X + STROKE_WIDTH) ||
                    // Right vertical stroke
                    (pix_x >= U_POS_X + LETTER_WIDTH - STROKE_WIDTH) && (pix_x < U_POS_X + LETTER_WIDTH) ||
                    // Bottom horizontal stroke
                    (pix_y >= START_Y + LETTER_HEIGHT - STROKE_WIDTH) && (pix_y < START_Y + LETTER_HEIGHT) &&
                    (pix_x >= U_POS_X + STROKE_WIDTH) && (pix_x < U_POS_X + LETTER_WIDTH - STROKE_WIDTH)
                  );

    // Letter S - S-shaped letter
    assign in_S = (pix_y >= START_Y) && (pix_y < START_Y + LETTER_HEIGHT) &&
                  (pix_x >= S_POS_X) && (pix_x < S_POS_X + LETTER_WIDTH) &&
                  (
                    // Top horizontal stroke
                    (pix_y >= START_Y) && (pix_y < START_Y + STROKE_WIDTH) &&
                    (pix_x >= S_POS_X + STROKE_WIDTH) && (pix_x < S_POS_X + LETTER_WIDTH - STROKE_WIDTH) ||
                    // Middle horizontal stroke
                    (pix_y >= START_Y + LETTER_HEIGHT/2 - STROKE_WIDTH/2) && 
                    (pix_y < START_Y + LETTER_HEIGHT/2 + STROKE_WIDTH/2) &&
                    (pix_x >= S_POS_X + STROKE_WIDTH) && (pix_x < S_POS_X + LETTER_WIDTH - STROKE_WIDTH) ||
                    // Bottom horizontal stroke
                    (pix_y >= START_Y + LETTER_HEIGHT - STROKE_WIDTH) && 
                    (pix_y < START_Y + LETTER_HEIGHT) &&
                    (pix_x >= S_POS_X + STROKE_WIDTH) && (pix_x < S_POS_X + LETTER_WIDTH - STROKE_WIDTH) ||
                    // Top left vertical curve
                    (pix_y >= START_Y) && (pix_y < START_Y + LETTER_HEIGHT/2) &&
                    (pix_x >= S_POS_X) && (pix_x < S_POS_X + STROKE_WIDTH) ||
                    // Bottom right vertical curve
                    (pix_y >= START_Y + LETTER_HEIGHT/2) && (pix_y < START_Y + LETTER_HEIGHT) &&
                    (pix_x >= S_POS_X + LETTER_WIDTH - STROKE_WIDTH) && (pix_x < S_POS_X + LETTER_WIDTH)
                  );

    // Letter T - T-shaped letter
    assign in_T = (pix_y >= START_Y) && (pix_y < START_Y + LETTER_HEIGHT) &&
                  (pix_x >= T_POS_X) && (pix_x < T_POS_X + LETTER_WIDTH) &&
                  (
                    // Top horizontal stroke
                    (pix_y >= START_Y) && (pix_y < START_Y + STROKE_WIDTH) &&
                    (pix_x >= T_POS_X) && (pix_x < T_POS_X + LETTER_WIDTH) ||
                    // Vertical stroke (centered)
                    (pix_y >= START_Y + STROKE_WIDTH) && (pix_y < START_Y + LETTER_HEIGHT) &&
                    (pix_x >= T_POS_X + LETTER_WIDTH/2 - STROKE_WIDTH/2) && 
                    (pix_x < T_POS_X + LETTER_WIDTH/2 + STROKE_WIDTH/2)
                  );

    // Letter E - E-shaped letter
    assign in_E = (pix_y >= START_Y) && (pix_y < START_Y + LETTER_HEIGHT) &&
                  (pix_x >= E_POS_X) && (pix_x < E_POS_X + LETTER_WIDTH) &&
                  (
                    // Left vertical stroke
                    (pix_x >= E_POS_X) && (pix_x < E_POS_X + STROKE_WIDTH) ||
                    // Top horizontal stroke
                    (pix_y >= START_Y) && (pix_y < START_Y + STROKE_WIDTH) &&
                    (pix_x >= E_POS_X + STROKE_WIDTH) && (pix_x < E_POS_X + LETTER_WIDTH) ||
                    // Middle horizontal stroke
                    (pix_y >= START_Y + LETTER_HEIGHT/2 - STROKE_WIDTH/2) && 
                    (pix_y < START_Y + LETTER_HEIGHT/2 + STROKE_WIDTH/2) &&
                    (pix_x >= E_POS_X + STROKE_WIDTH) && (pix_x < E_POS_X + LETTER_WIDTH) ||
                    // Bottom horizontal stroke
                    (pix_y >= START_Y + LETTER_HEIGHT - STROKE_WIDTH) && 
                    (pix_y < START_Y + LETTER_HEIGHT) &&
                    (pix_x >= E_POS_X + STROKE_WIDTH) && (pix_x < E_POS_X + LETTER_WIDTH)
                  );

    // Letter N - N-shaped letter (vertical + diagonal + vertical)
    assign in_N = (pix_y >= START_Y) && (pix_y < START_Y + LETTER_HEIGHT) &&
                  (pix_x >= N_POS_X) && (pix_x < N_POS_X + LETTER_WIDTH) &&
                  (
                    // Left vertical stroke
                    (pix_x >= N_POS_X) && (pix_x < N_POS_X + STROKE_WIDTH) ||
                    // Right vertical stroke
                    (pix_x >= N_POS_X + LETTER_WIDTH - STROKE_WIDTH) && (pix_x < N_POS_X + LETTER_WIDTH) ||
                    // Diagonal (connect left bottom to right top)
                    (pix_x - N_POS_X >= ((pix_y - START_Y) * LETTER_WIDTH) / LETTER_HEIGHT) &&
                    (pix_x - N_POS_X <= ((pix_y - START_Y) * LETTER_WIDTH) / LETTER_HEIGHT + STROKE_WIDTH) &&
                    (pix_x >= N_POS_X + STROKE_WIDTH) && (pix_x < N_POS_X + LETTER_WIDTH - STROKE_WIDTH)
                  );

    // Letter D - D-shaped letter (vertical + curved right)
    assign in_D = (pix_y >= START_Y) && (pix_y < START_Y + LETTER_HEIGHT) &&
                  (pix_x >= D_POS_X) && (pix_x < D_POS_X + LETTER_WIDTH) &&
                  (
                    // 左竖线
                    (pix_x >= D_POS_X) && (pix_x < D_POS_X + STROKE_WIDTH) ||
                    
                    // 上横线（短一些）
                    (pix_y >= START_Y) && (pix_y < START_Y + STROKE_WIDTH) &&
                    (pix_x >= D_POS_X + STROKE_WIDTH) && (pix_x < D_POS_X + LETTER_WIDTH - 10) ||
                    
                    // 下横线（短一些）
                    (pix_y >= START_Y + LETTER_HEIGHT - STROKE_WIDTH) && (pix_y < START_Y + LETTER_HEIGHT) &&
                    (pix_x >= D_POS_X + STROKE_WIDTH) && (pix_x < D_POS_X + LETTER_WIDTH - 10) ||
                    
                    // 右竖线（连接上下横线）
                    (pix_y >= START_Y + STROKE_WIDTH) && (pix_y < START_Y + LETTER_HEIGHT - STROKE_WIDTH) &&
                    (pix_x >= D_POS_X + LETTER_WIDTH - STROKE_WIDTH) && (pix_x < D_POS_X + LETTER_WIDTH)
                  );

    // Color generation tasks
    task process_cll; 
        begin
            if((pix_x >= 0) && (pix_x < (H_VALID/10)*1))
                pix_data <= RED;
            else if((pix_x >= (H_VALID/10)*1) && (pix_x < (H_VALID/10)*2))
                pix_data <= ORANGE;
            else if((pix_x >= (H_VALID/10)*2) && (pix_x < (H_VALID/10)*3))
                pix_data <= YELLOW;
            else if((pix_x >= (H_VALID/10)*3) && (pix_x < (H_VALID/10)*4))
                pix_data <= GREEN;
            else if((pix_x >= (H_VALID/10)*4) && (pix_x < (H_VALID/10)*5))
                pix_data <= CYAN;
            else if((pix_x >= (H_VALID/10)*5) && (pix_x < (H_VALID/10)*6))
                pix_data <= BLUE;
            else if((pix_x >= (H_VALID/10)*6) && (pix_x < (H_VALID/10)*7))
                pix_data <= PURPPLE;
            else if((pix_x >= (H_VALID/10)*7) && (pix_x < (H_VALID/10)*8))
                pix_data <= BLACK;
            else if((pix_x >= (H_VALID/10)*8) && (pix_x < (H_VALID/10)*9))
                pix_data <= WHITE;
            else if((pix_x >= (H_VALID/10)*9) && (pix_x < H_VALID))
                pix_data <= GRAY;
            else
                pix_data <= BLACK;
        end
    endtask
     
    task process_MUST;
        begin
            if (!sys_rst_n) begin
                pix_data <= BLACK;
            end else begin
                // Check if current pixel is within any letter
                if (in_M || in_U || in_S || in_T) begin
                    pix_data <= WHITE;  // White letters
                end else begin
                    pix_data <= BACKGROUND_COLOR;  // Black background
                end
            end
        end
    endtask
     
    task process_END;
        begin
            if (!sys_rst_n) begin
                pix_data <= BLACK;
            end else begin
                // Check if current pixel is within any letter of "END"
                if (in_E || in_N || in_D) begin
                    pix_data <= WHITE;  // White letters
                end else begin
                    pix_data <= BACKGROUND_COLOR;  // Black background
                end
            end
        end
    endtask

    always @(posedge vga_clk or negedge sys_rst_n) begin
        if(sys_rst_n == 1'b0)
            pix_data <= 16'd0;
        else begin
            case(st_cur)
                CLLBAR: process_cll();
                MUST:   process_MUST();
                END:    process_END();
                default: pix_data <= BLACK;
            endcase
        end
    end

    always @(*) begin            // State machine
        case(st_cur)
            CLLBAR: begin
                if(n_key_pressed)
                    st_next = MUST;
                else
                    st_next = CLLBAR;
            end
            MUST: begin
                if(n_key_pressed)
                    st_next = END;
                else 
                    st_next = MUST;
            end
            END: begin
                if(n_key_pressed)
                    st_next = CLLBAR;
                else 
                    st_next = END;
            end
            default: st_next = CLLBAR;
        endcase
    end
     
    n_button n_button_inst(
        .clk(vga_clk),
        .reset_n(sys_rst_n),
		  .up(up),
        .n_key_pressed(n_key_pressed)
    );

endmodule