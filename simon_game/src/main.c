#include "platform.h"
#include "xparameters.h"
#include "xil_printf.h"
#include "xgpio.h"
#include "xuartlite_l.h"
#include "sleep.h"
#include "game_ip_drv.h"

/* ------------------------- Dia chi phan cung ------------------------- */
#if defined(XPAR_GAME_IP_0_S00_AXI_BASEADDR)
#define GAME_BASE  XPAR_GAME_IP_0_S00_AXI_BASEADDR
#elif defined(XPAR_GAME_IP_0_BASEADDR)
#define GAME_BASE  XPAR_GAME_IP_0_BASEADDR
#else
#define GAME_BASE  0x44A00000U
#endif

#if defined(XPAR_AXI_UARTLITE_0_BASEADDR)
#define UART_BASE  XPAR_AXI_UARTLITE_0_BASEADDR
#elif defined(XPAR_UARTLITE_0_BASEADDR)
#define UART_BASE  XPAR_UARTLITE_0_BASEADDR
#else
#define UART_BASE  0x40600000U
#endif

/* --------------------------- Bang do kho ----------------------------- */
typedef struct {
    u8          MaxRound;
    u16         ShowMs;
    u16         GapMs;
    const char *Name;
} Level;

static const Level LEVELS[4] = {
    {  4, 600, 250, "DE (4 vong)"        },   /* SW = 00 */
    {  8, 450, 180, "VUA (8 vong)"       },   /* SW = 01 */
    { 12, 300, 120, "KHO (12 vong)"      },   /* SW = 10 */
    { 16, 200, 100, "SIEU TOC (16 vong)" },   /* SW = 11 */
};

/* --------------------------- Bien toan cuc --------------------------- */
static GameIp GGame;
static XGpio  GSw;
static int    GHasSw = 0;
static int    GHint  = 0;
static u16    GSeed  = 0xACE1U;

/* ------------------------------ Tien ich ----------------------------- */

/* Doc 1 ky tu tu UART, khong chan. Tra ve -1 neu chua co ky tu. */
static int Uart_GetChar(void)
{
    if (XUartLite_IsReceiveEmpty(UART_BASE)) {
        return -1;
    }
    return (int)XUartLite_ReadReg(UART_BASE, XUL_RX_FIFO_OFFSET) & 0xFF;
}

/* Doi phim -> so mau (0..3), hoac -1 neu khong hop le */
static int Key_To_Color(int ch)
{
    switch (ch) {
        case '0': case 'r': case 'R': return 0;
        case '1': case 'g': case 'G': return 1;
        case '2': case 'b': case 'B': return 2;
        case '3': case 'y': case 'Y': return 3;
        default:                      return -1;
    }
}

/* Doi cho den khi nguoi choi nha het cac nut */
static void Wait_ButtonRelease(void)
{
    GameIp_Status st;
    do {
        usleep(1000);
        GameIp_GetStatus(&GGame, &st);
    } while (st.BtnDebounced != 0U);
}

static void Run_SelfTest(void)
{
    xil_printf("[TEST] Dang chay GameIp_SelfTest()...\r\n");
    if (GameIp_SelfTest(&GGame) == XST_SUCCESS) {
        xil_printf("[TEST] >>> PASS: phan cung AXI4-Lite hoat dong tot!\r\n");
    } else {
        xil_printf("[TEST] >>> FAIL: kiem tra lai IP!\r\n");
    }
}

static void Print_Banner(void)
{
    xil_printf("\r\n============================================================\r\n");
    xil_printf("  TRO CHOI SIMON - Arty A7-35T | BaseAddr: 0x%08lx\r\n",
               (unsigned long)GAME_BASE);
    xil_printf("  BTN0=DO | BTN1=XANH LA | BTN2=DUONG | BTN3=VANG\r\n");
    xil_printf("  SW[1:0]: 00=De | 01=Vua | 10=Kho | 11=Sieu toc\r\n");
    xil_printf("  UART   : 0..3 / r g b y = nhap mau\r\n");
    xil_printf("           s = van moi | t = self-test | h = goi y\r\n");
    xil_printf("============================================================\r\n");
}

/* ----------------------------- Van choi ------------------------------ */

static void Start_NewGame(u32 entropy)
{
    /* Doc do kho tu 2 switch (neu khong co GPIO thi mac dinh muc De) */
    u32 sw = GHasSw ? (XGpio_DiscreteRead(&GSw, 1) & 0x03U) : 0U;
    const Level *lv = &LEVELS[sw];

    GameIp_Config cfg;
    cfg.MaxRound = lv->MaxRound;
    cfg.ShowMs   = lv->ShowMs;
    cfg.GapMs    = lv->GapMs;
    GameIp_SetConfig(&GGame, &cfg);

    /* Tron bo dem thoi gian vao seed de moi van co chuoi mau khac nhau */
    GSeed = (u16)(((GSeed * 25173U) + 13849U) ^ entropy);
    if (GSeed == 0U) {
        GSeed = 0xBEEFU;
    }
    GameIp_StartWithSeed(&GGame, GSeed);

    xil_printf("\r\n>>> VAN MOI | %s | Show=%ums, Gap=%ums | Seed=0x%04X\r\n",
               lv->Name, (unsigned)lv->ShowMs, (unsigned)lv->GapMs, GSeed);
}

/* In cac su kien khi trang thai game thay doi so voi lan quet truoc */
static void Print_Events(const GameIp_Status *st, const GameIp_Status *prev)
{
    /* Bat dau vong moi */
    if (st->Busy && st->CurrentRound != prev->CurrentRound) {
        xil_printf("\r\n--- [VONG %u] Quan sat chuoi %u mau tren LED ---\r\n",
                   st->CurrentRound, st->CurrentRound);
    }

    /* Goi y: in mau dang sang (chi khi bat che do 'h') */
    if (GHint && st->ActiveValid && !prev->ActiveValid) {
        xil_printf("  [Goi y] %s\r\n", GameIp_ColorName(st->ActiveColor));
    }

    /* Den luot nguoi choi / nhap dung 1 buoc */
    if (st->WaitInput && !prev->WaitInput) {
        xil_printf("  [Luot ban] Buoc %u/%u: \r\n",
                   st->CurrentStep + 1U, st->CurrentRound);
    } else if (st->WaitInput && st->CurrentStep != prev->CurrentStep) {
        xil_printf("    + Dung (%s)! Tiep buoc %u/%u...\r\n",
                   GameIp_ColorName(st->LastInputColor),
                   st->CurrentStep + 1U, st->CurrentRound);
    }

    /* Hoan thanh 1 vong */
    if (st->Score != prev->Score && st->Score > 0U && !st->Win) {
        xil_printf("  >>> Xong vong %u | Diem: %u\r\n", st->Score, st->Score);
    }

    /* Thang */
    if (st->Win && !prev->Win) {
        xil_printf("\r\n*** CHIEN THANG! Ban da vuot qua %u vong! ***\r\n", st->Score);
        xil_printf("-> Nhan nut BTN bat ky (hoac phim 's') de choi tiep.\r\n");
    }

    /* Thua */
    if (st->Fail && !prev->Fail) {
        xil_printf("\r\n!!! GAME OVER tai vong %u, buoc %u !!!\r\n",
                   st->CurrentRound, st->CurrentStep + 1U);
        xil_printf("    Ban nhap : %s\r\n", GameIp_ColorName(st->LastInputColor));
        xil_printf("    Dap an   : %s\r\n", GameIp_ColorName(st->ExpectedColor));
        xil_printf("    Tong diem: %u vong\r\n", st->Score);
        xil_printf("-> Nhan nut BTN bat ky (hoac phim 's') de choi lai.\r\n");
    }
}

/* Xu ly phim tu may tinh. Tra ve 1 neu da bat dau van moi (can doc lai status). */
static int Handle_Uart(int ch, const GameIp_Status *st, u32 tick)
{
    switch (ch) {
        case 's': case 'S': case 'n': case 'N':
            Start_NewGame(tick);
            return 1;

        case 'h': case 'H':
            GHint = !GHint;
            xil_printf("[UART] Goi y: %s\r\n", GHint ? "BAT" : "TAT");
            return 0;

        case 't': case 'T':
            Run_SelfTest();
            Start_NewGame(tick);
            return 1;

        default:
            if (st->WaitInput) {
                int color = Key_To_Color(ch);
                if (color >= 0) {
                    GameIp_SendColor(&GGame, (u8)color);
                }
            }
            return 0;
    }
}

/* ------------------------------- main -------------------------------- */

int main(void)
{
    GameIp_Status st, prev;
    u32 tick        = 1U;   /* bo dem tu do, dung lam entropy cho seed */
    u32 cooldown_ms = 0U;   /* khoa nut ngan sau khi ket thuc van */
    u8  armed       = 1U;   /* 1 = nut BTN duoc phep bat dau van moi */

    init_platform();

#ifdef XPAR_AXI_GPIO_0_DEVICE_ID
    if (XGpio_Initialize(&GSw, XPAR_AXI_GPIO_0_DEVICE_ID) == XST_SUCCESS) {
        XGpio_SetDataDirection(&GSw, 1, 0xFFFFFFFFU);
        GHasSw = 1;
    }
#endif

    GameIp_Init(&GGame, GAME_BASE);
    Print_Banner();
    Run_SelfTest();

    usleep(300000);
    Start_NewGame(0x1234U);
    GameIp_GetStatus(&GGame, &prev);

    while (1) {
        tick++;
        GameIp_GetStatus(&GGame, &st);

        /* 1. In thong bao khi trang thai thay doi */
        Print_Events(&st, &prev);

        /* 2. Van vua ket thuc: khoa nut 400 ms, bat buoc nha tay truoc khi choi lai */
        if ((st.Win && !prev.Win) || (st.Fail && !prev.Fail)) {
            cooldown_ms = 400U;
            armed       = 0U;
        }

        /* 3. Bam nut BTN de choi lai (khi dang Thang / Thua / Idle) */
        if (st.Win || st.Fail || st.State == GAME_STATE_IDLE) {
            if (cooldown_ms > 0U) {
                cooldown_ms--;
            } else if (st.BtnDebounced == 0U) {
                armed = 1U;                 /* da nha tay -> san sang */
            } else if (armed) {
                Wait_ButtonRelease();       /* tranh nut bi tinh vao vong 1 */
                Start_NewGame(tick);
                GameIp_GetStatus(&GGame, &st);
            }
        }

        /* 4. Xu ly phim tu UART */
        int ch = Uart_GetChar();
        if (ch >= 0 && Handle_Uart(ch, &st, tick)) {
            GameIp_GetStatus(&GGame, &st);
        }

        prev = st;
        usleep(1000);   /* quet moi 1 ms */
    }

    return 0;
}
