/******************************************************************************
 * File   : game_ip_drv.h
 * De 72  : Thu vien Driver (.h rieng) cho Custom IP game_ip_v1_0 (AXI4-Lite)
 * Kit    : Digilent Arty A7-35T (MicroBlaze @ 100 MHz)
 ******************************************************************************/

#ifndef GAME_IP_DRV_H
#define GAME_IP_DRV_H

#include "xil_types.h"
#include "xil_io.h"
#include "xstatus.h"

#ifdef __cplusplus
extern "C" {
#endif

/* ============================================================================
 * 1. Dinh nghia Offset cac thanh ghi AXI4-Lite cua game_ip_v1_0
 * ============================================================================ */
#define GAME_IP_REG_CTRL_OFFSET       0x00U  /* W/R: Dieu khien xung tu xoa      */
#define GAME_IP_REG_CONFIG_OFFSET     0x04U  /* R/W: Cau hinh so vong & toc do   */
#define GAME_IP_REG_SEED_OFFSET       0x08U  /* R/W: Hat giong 16-bit cho LFSR   */
#define GAME_IP_REG_SW_INPUT_OFFSET   0x0CU  /* W/R: Nhap mau tu phan mem / Debug*/
#define GAME_IP_REG_STATUS_OFFSET     0x10U  /* R  : Trang thai FSM & co su kien */
#define GAME_IP_REG_PROGRESS_OFFSET   0x14U  /* R  : Vong, buoc hien tai & diem  */

/* ============================================================================
 * 2. Dinh nghia cac Bit Mask trong tung thanh ghi
 * ============================================================================ */
/* Thanh ghi REG_CTRL (0x00) */
#define GAME_IP_CTRL_START_MASK       (1UL << 0)
#define GAME_IP_CTRL_SOFT_RST_MASK    (1UL << 1)
#define GAME_IP_CTRL_SEED_LOAD_MASK   (1UL << 2)
#define GAME_IP_CTRL_IRQ_CLR_MASK     (1UL << 3)

/* Thanh ghi REG_STATUS (0x10) */
#define GAME_IP_STAT_STATE_MASK       0x0000000FUL
#define GAME_IP_STAT_BUSY_MASK        (1UL << 4)
#define GAME_IP_STAT_SHOWING_MASK     (1UL << 5)
#define GAME_IP_STAT_WAIT_INPUT_MASK  (1UL << 6)
#define GAME_IP_STAT_WIN_MASK         (1UL << 7)
#define GAME_IP_STAT_FAIL_MASK        (1UL << 8)
#define GAME_IP_STAT_IRQ_PEND_MASK    (1UL << 9)
#define GAME_IP_STAT_ACT_VALID_MASK   (1UL << 10)
#define GAME_IP_STAT_ACT_COLOR_SHIFT  12U
#define GAME_IP_STAT_BTN_DEB_SHIFT    16U

/* ============================================================================
 * 3. Ma trang thai FSM & Ma mau Simon
 * ============================================================================ */
typedef enum {
    GAME_STATE_IDLE       = 0,
    GAME_STATE_GEN        = 1,
    GAME_STATE_PRE_SHOW   = 2,
    GAME_STATE_SHOW_ON    = 3,
    GAME_STATE_SHOW_GAP   = 4,
    GAME_STATE_WAIT_INPUT = 5,
    GAME_STATE_CHECK      = 6,
    GAME_STATE_WIN        = 7,
    GAME_STATE_FAIL       = 8
} GameIp_FsmState;

typedef enum {
    GAME_COLOR_RED    = 0, /* LD0 Do         + LD4 | Nut BTN0 */
    GAME_COLOR_GREEN  = 1, /* LD1 Xanh la    + LD5 | Nut BTN1 */
    GAME_COLOR_BLUE   = 2, /* LD2 Xanh duong + LD6 | Nut BTN2 */
    GAME_COLOR_YELLOW = 3  /* LD3 Vang       + LD7 | Nut BTN3 */
} GameIp_Color;

/* ============================================================================
 * 4. Cau truc du lieu quan ly thiet bi, cau hinh va trang thai
 * ============================================================================ */
typedef struct {
    UINTPTR BaseAddr;
    u32     IsReady;
} GameIp;

typedef struct {
    u8  MaxRound;   /* So vong can vuot qua de thang (1..16) */
    u16 ShowMs;     /* Thoi gian sang moi mau (ms, 1..4095)  */
    u16 GapMs;      /* Thoi gian nghi giua 2 mau (ms, 1..4095)*/
} GameIp_Config;

typedef struct {
    GameIp_FsmState State;
    u8  Busy;
    u8  Showing;
    u8  WaitInput;
    u8  Win;
    u8  Fail;
    u8  IrqPending;
    u8  ActiveValid;
    u8  ActiveColor;
    u8  BtnDebounced;  /* Trang thai 4 nut BTN3..BTN0 da chong doi */
    u8  CurrentRound;  /* Vong hien tai (1..16) */
    u8  CurrentStep;   /* Buoc hien tai trong vong (0..Round-1) */
    u8  Score;         /* Diem so (so vong da vuot qua) */
    u8  LastInputColor;
    u8  ExpectedColor;
} GameIp_Status;

/* Macro truy cap thanh ghi muc thap */
#define GameIp_WriteReg(BaseAddr, Offset, Data) \
    Xil_Out32((BaseAddr) + (Offset), (u32)(Data))

#define GameIp_ReadReg(BaseAddr, Offset) \
    Xil_In32((BaseAddr) + (Offset))

/* ============================================================================
 * 5. Nguyen mau ham API cua Driver
 * ============================================================================ */
int         GameIp_Init(GameIp *InstancePtr, UINTPTR BaseAddr);
void        GameIp_Reset(GameIp *InstancePtr);
void        GameIp_SetConfig(GameIp *InstancePtr, const GameIp_Config *CfgPtr);
void        GameIp_GetConfig(GameIp *InstancePtr, GameIp_Config *CfgPtr);
void        GameIp_SetSeed(GameIp *InstancePtr, u16 Seed, int LoadNow);
void        GameIp_Start(GameIp *InstancePtr);
void        GameIp_StartWithSeed(GameIp *InstancePtr, u16 Seed);
void        GameIp_SendColor(GameIp *InstancePtr, u8 Color);
void        GameIp_ClearIrq(GameIp *InstancePtr);
void        GameIp_GetStatus(GameIp *InstancePtr, GameIp_Status *StatusPtr);
const char *GameIp_ColorName(u8 Color);
const char *GameIp_StateName(GameIp_FsmState State);
int         GameIp_SelfTest(GameIp *InstancePtr);

#ifdef __cplusplus
}
#endif

#endif /* GAME_IP_DRV_H */
