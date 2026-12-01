`timescale 1ns/1ps

module axi4_lite_slave (

    input  logic        ACLK,
    input  logic        ARESETn,

    // Write address channel
    input  logic [31:0] AWADDR,
    input  logic [2:0]  AWPROT,
    input  logic        AWVALID,
    output logic        AWREADY,

    // Write data channel
    input  logic [31:0] WDATA,
    input  logic [3:0]  WSTRB,
    input  logic        WVALID,
    output logic        WREADY,

    // Write response channel
    output logic [1:0]  BRESP,
    output logic        BVALID,
    input  logic        BREADY,

    // Read address channel
    input  logic [31:0] ARADDR,
    input  logic [2:0]  ARPROT,
    input  logic        ARVALID,
    output logic        ARREADY,

    // Read data channel
    output logic [31:0] RDATA,
    output logic [1:0]  RRESP,
    output logic        RVALID,
    input  logic        RREADY
);

    // Response codes
    localparam logic [1:0] OKAY   = 2'b00;
    localparam logic [1:0] SLVERR = 2'b10;
    localparam logic [1:0] DECERR = 2'b11;

    // Register bank
    logic [31:0] reg0;
    logic [31:0] reg1;
    logic [31:0] reg2;

    localparam logic [31:0] REG3 = 32'h12345678;

    // Temporary write storage
    logic [31:0] awaddr_reg;
    logic [31:0] wdata_reg;
    logic [3:0]  wstrb_reg;

    // Temporary read storage
    logic [31:0] araddr_reg;

    // Write FSM states
    typedef enum logic [2:0] {
        IDLE,
        WAIT_W,
        WAIT_AW,
        EXECUTE,
        RESP
    } write_state_t;

    write_state_t write_state;

    // Read FSM states
    typedef enum logic [1:0] {
        READ_IDLE,
        READ_EXECUTE,
        READ_RESP
    } read_state_t;

    read_state_t read_state;

    // =====================================
    // HANDSHAKE OUTPUT LOGIC
    // =====================================

    assign AWREADY = ARESETn &&
                     ((write_state == IDLE) ||
                      (write_state == WAIT_AW));

    assign WREADY = ARESETn &&
                    ((write_state == IDLE) ||
                     (write_state == WAIT_W));

    assign BVALID = ARESETn &&
                    (write_state == RESP);

    assign ARREADY = ARESETn &&
                     (read_state == READ_IDLE);

    assign RVALID = ARESETn &&
                    (read_state == READ_RESP);

    // =====================================
    // WRITE FSM CONTROLLER
    // =====================================

    always_ff @(posedge ACLK or negedge ARESETn) begin

        if (!ARESETn) begin

            write_state <= IDLE;
            awaddr_reg  <= 32'h0;
            wdata_reg   <= 32'h0;
            wstrb_reg   <= 4'h0;
            BRESP       <= OKAY;

        end
        else begin

            case (write_state)

                IDLE: begin

                    if (AWVALID && AWREADY)
                        awaddr_reg <= AWADDR;

                    if (WVALID && WREADY) begin
                        wdata_reg <= WDATA;
                        wstrb_reg <= WSTRB;
                    end

                    if ((AWVALID && AWREADY) &&
                        (WVALID && WREADY))
                        write_state <= EXECUTE;

                    else if (AWVALID && AWREADY)
                        write_state <= WAIT_W;

                    else if (WVALID && WREADY)
                        write_state <= WAIT_AW;

                end

                WAIT_W: begin

                    if (WVALID && WREADY) begin
                        wdata_reg   <= WDATA;
                        wstrb_reg   <= WSTRB;
                        write_state <= EXECUTE;
                    end

                end

                WAIT_AW: begin

                    if (AWVALID && AWREADY) begin
                        awaddr_reg  <= AWADDR;
                        write_state <= EXECUTE;
                    end

                end

                EXECUTE: begin

                    case (awaddr_reg)

                        32'h00,
                        32'h04,
                        32'h08: BRESP <= OKAY;

                        32'h0C: BRESP <= SLVERR;

                        default: BRESP <= DECERR;

                    endcase

                    write_state <= RESP;

                end

                RESP: begin

                    if (BVALID && BREADY)
                        write_state <= IDLE;

                end

                default: write_state <= IDLE;

            endcase
        end
    end

    // =====================================
    // REGISTER BANK DATAPATH
    // =====================================

    always_ff @(posedge ACLK or negedge ARESETn) begin

        if (!ARESETn) begin

            reg0 <= 32'h0;
            reg1 <= 32'h0;
            reg2 <= 32'h0;

        end
        else if (write_state == EXECUTE) begin

            case (awaddr_reg)

                32'h00: begin
                    for (int i = 0; i < 4; i++) begin
                        if (wstrb_reg[i])
                            reg0[i*8 +: 8] <=
                                wdata_reg[i*8 +: 8];
                    end
                end

                32'h04: begin
                    for (int i = 0; i < 4; i++) begin
                        if (wstrb_reg[i])
                            reg1[i*8 +: 8] <=
                                wdata_reg[i*8 +: 8];
                    end
                end
                32'h08: begin
                    for (int i = 0; i < 4; i++) begin
                        if (wstrb_reg[i])
                            reg2[i*8 +: 8] <=
                                wdata_reg[i*8 +: 8];
                    end
                end
                default: begin end
            endcase
        end
    end
    // =====================================
    // READ FSM CONTROLLER
    // =====================================
    always_ff @(posedge ACLK or negedge ARESETn) begin
        if (!ARESETn) begin
            read_state <= READ_IDLE;
            araddr_reg <= 32'h0;
            RDATA      <= 32'h0;
            RRESP      <= OKAY;
        end
        else begin
            case (read_state)
                READ_IDLE: begin
                    if (ARVALID && ARREADY) begin
                        araddr_reg <= ARADDR;
                        read_state <= READ_EXECUTE;
                    end
                end
                READ_EXECUTE: begin
                    case (araddr_reg)
                        32'h00: begin
                            RDATA <= reg0;
                            RRESP <= OKAY;
                        end
                        32'h04: begin
                            RDATA <= reg1;
                            RRESP <= OKAY;
                        end
                        32'h08: begin
                            RDATA <= reg2;
                            RRESP <= OKAY;
                        end
                        32'h0C: begin
                            RDATA <= REG3;
                            RRESP <= OKAY;
                        end
                        default: begin
                            RDATA <= 32'h00000000;
                            RRESP <= DECERR;
                        end
                    endcase
                    read_state <= READ_RESP;
                end
                READ_RESP: begin
                    if (RVALID && RREADY)
                        read_state <= READ_IDLE;
                end
                default: read_state <= READ_IDLE;
            endcase
        end
    end
endmodule