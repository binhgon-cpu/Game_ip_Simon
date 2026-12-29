/* game_ip_drv.h: Driver cho Custom IP game_ip_v1_0 (AXI4-Lite) */

#ifndef GAME_IP_DRV_H
#define GAME_IP_DRV_H

#include "xil_types.h"
#include "xil_io.h"
#include "xstatus.h"

#ifdef __cplusplus
extern "C" {
#endif

/* Register offsets */
#define GAME_IP_REG_CTRL_OFFSET       0x00U
#define GAME_IP_REG_CONFIG_OFFSET     0x04U
#define GAME_IP_REG_SEED_OFFSET       0x08U
#define GAME_IP_REG_SW_INPUT_OFFSET   0x0CU
#define GAME_IP_REG_STATUS_OFFSET     0x10U
#define GAME_IP_REG_PROGRESS_OFFSET   0x14U

/* REG_CTRL (0x00) bit masks */
#define GAME_IP_CTRL_START_MASK       (1UL << 0)
#define GAME_IP_CTRL_SOFT_RST_MASK    (1UL << 1)
#define GAME_IP_CTRL_SEED_LOAD_MASK   (1UL << 2)
#define GAME_IP_CTRL_IRQ_CLR_MASK     (1UL << 3)

/* REG_STATUS (0x10) bit masks */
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
    GAME_COLOR_RED    = 0, /* LD0 / BTN0 */
    GAME_COLOR_GREEN  = 1, /* LD1 / BTN1 */
    GAME_COLOR_BLUE   = 2, /* LD2 / BTN2 */
    GAME_COLOR_YELLOW = 3  /* LD3 / BTN3 */
} GameIp_Color;

typedef struct {
    UINTPTR BaseAddr;
    u32     IsReady;
} GameIp;

typedef struct {
    u8  MaxRound;
    u16 ShowMs;
    u16 GapMs;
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
    u8  BtnDebounced;
    u8  CurrentRound;
    u8  CurrentStep;
    u8  Score;
    u8  LastInputColor;
    u8  ExpectedColor;
} GameIp_Status;

#define GameIp_WriteReg(BaseAddr, Offset, Data) \
    Xil_Out32((BaseAddr) + (Offset), (u32)(Data))

#define GameIp_ReadReg(BaseAddr, Offset) \
    Xil_In32((BaseAddr) + (Offset))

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
