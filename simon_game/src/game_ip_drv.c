/******************************************************************************
 * File   : game_ip_drv.c
 * De 72  : Cai dat Driver (.c rieng) cho Custom IP game_ip_v1_0 (AXI4-Lite)
 ******************************************************************************/

#include "game_ip_drv.h"

int GameIp_Init(GameIp *InstancePtr, UINTPTR BaseAddr)
{
    if (InstancePtr == NULL || BaseAddr == 0U) {
        return XST_FAILURE;
    }
    InstancePtr->BaseAddr = BaseAddr;
    InstancePtr->IsReady  = XIL_COMPONENT_IS_READY;
    GameIp_Reset(InstancePtr);
    return XST_SUCCESS;
}

void GameIp_Reset(GameIp *InstancePtr)
{
    GameIp_WriteReg(InstancePtr->BaseAddr, GAME_IP_REG_CTRL_OFFSET,
                    GAME_IP_CTRL_SOFT_RST_MASK | GAME_IP_CTRL_IRQ_CLR_MASK);
}

void GameIp_SetConfig(GameIp *InstancePtr, const GameIp_Config *CfgPtr)
{
    u32 max_r   = ((u32)CfgPtr->MaxRound) & 0x3FU;
    u32 show_ms = ((u32)CfgPtr->ShowMs)   & 0xFFFU;
    u32 gap_ms  = ((u32)CfgPtr->GapMs)    & 0xFFFU;
    u32 reg_val = (gap_ms << 20) | (show_ms << 8) | max_r;

    GameIp_WriteReg(InstancePtr->BaseAddr, GAME_IP_REG_CONFIG_OFFSET, reg_val);
}

void GameIp_GetConfig(GameIp *InstancePtr, GameIp_Config *CfgPtr)
{
    u32 reg_val = GameIp_ReadReg(InstancePtr->BaseAddr, GAME_IP_REG_CONFIG_OFFSET);
    CfgPtr->MaxRound = (u8)(reg_val & 0x3FU);
    CfgPtr->ShowMs   = (u16)((reg_val >> 8)  & 0xFFFU);
    CfgPtr->GapMs    = (u16)((reg_val >> 20) & 0xFFFU);
}

void GameIp_SetSeed(GameIp *InstancePtr, u16 Seed, int LoadNow)
{
    u16 safe_seed = (Seed == 0U) ? 0xACE1U : Seed;
    GameIp_WriteReg(InstancePtr->BaseAddr, GAME_IP_REG_SEED_OFFSET, (u32)safe_seed);
    if (LoadNow) {
        GameIp_WriteReg(InstancePtr->BaseAddr, GAME_IP_REG_CTRL_OFFSET,
                        GAME_IP_CTRL_SEED_LOAD_MASK);
    }
}

void GameIp_Start(GameIp *InstancePtr)
{
    GameIp_WriteReg(InstancePtr->BaseAddr, GAME_IP_REG_CTRL_OFFSET,
                    GAME_IP_CTRL_START_MASK | GAME_IP_CTRL_IRQ_CLR_MASK);
}

void GameIp_StartWithSeed(GameIp *InstancePtr, u16 Seed)
{
    u16 safe_seed = (Seed == 0U) ? 0xACE1U : Seed;
    GameIp_WriteReg(InstancePtr->BaseAddr, GAME_IP_REG_SEED_OFFSET, (u32)safe_seed);
    GameIp_WriteReg(InstancePtr->BaseAddr, GAME_IP_REG_CTRL_OFFSET,
                    GAME_IP_CTRL_SEED_LOAD_MASK | GAME_IP_CTRL_START_MASK | GAME_IP_CTRL_IRQ_CLR_MASK);
}

void GameIp_SendColor(GameIp *InstancePtr, u8 Color)
{
    GameIp_WriteReg(InstancePtr->BaseAddr, GAME_IP_REG_SW_INPUT_OFFSET,
                    (u32)(Color & 0x03U));
}

void GameIp_ClearIrq(GameIp *InstancePtr)
{
    GameIp_WriteReg(InstancePtr->BaseAddr, GAME_IP_REG_CTRL_OFFSET,
                    GAME_IP_CTRL_IRQ_CLR_MASK);
}

void GameIp_GetStatus(GameIp *InstancePtr, GameIp_Status *StatusPtr)
{
    u32 st   = GameIp_ReadReg(InstancePtr->BaseAddr, GAME_IP_REG_STATUS_OFFSET);
    u32 prog = GameIp_ReadReg(InstancePtr->BaseAddr, GAME_IP_REG_PROGRESS_OFFSET);
    u32 dbg  = GameIp_ReadReg(InstancePtr->BaseAddr, GAME_IP_REG_SW_INPUT_OFFSET);

    StatusPtr->State          = (GameIp_FsmState)(st & GAME_IP_STAT_STATE_MASK);
    StatusPtr->Busy           = (st & GAME_IP_STAT_BUSY_MASK)       ? 1U : 0U;
    StatusPtr->Showing        = (st & GAME_IP_STAT_SHOWING_MASK)    ? 1U : 0U;
    StatusPtr->WaitInput      = (st & GAME_IP_STAT_WAIT_INPUT_MASK) ? 1U : 0U;
    StatusPtr->Win            = (st & GAME_IP_STAT_WIN_MASK)        ? 1U : 0U;
    StatusPtr->Fail           = (st & GAME_IP_STAT_FAIL_MASK)       ? 1U : 0U;
    StatusPtr->IrqPending     = (st & GAME_IP_STAT_IRQ_PEND_MASK)   ? 1U : 0U;
    StatusPtr->ActiveValid    = (st & GAME_IP_STAT_ACT_VALID_MASK)  ? 1U : 0U;
    StatusPtr->ActiveColor    = (u8)((st >> GAME_IP_STAT_ACT_COLOR_SHIFT) & 0x03U);
    StatusPtr->BtnDebounced   = (u8)((st >> GAME_IP_STAT_BTN_DEB_SHIFT)   & 0x0FU);

    StatusPtr->CurrentRound   = (u8)(prog & 0x3FU);
    StatusPtr->CurrentStep    = (u8)((prog >> 8)  & 0x3FU);
    StatusPtr->Score          = (u8)((prog >> 16) & 0x3FU);

    StatusPtr->LastInputColor = (u8)(dbg & 0x03U);
    StatusPtr->ExpectedColor  = (u8)((dbg >> 2) & 0x03U);
}

const char *GameIp_ColorName(u8 Color)
{
    switch (Color & 0x03U) {
        case 0:  return "0:DO (LD0/BTN0)";
        case 1:  return "1:XANH LA (LD1/BTN1)";
        case 2:  return "2:XANH DUONG (LD2/BTN2)";
        default: return "3:VANG (LD3/BTN3)";
    }
}

const char *GameIp_StateName(GameIp_FsmState State)
{
    switch (State) {
        case GAME_STATE_IDLE:       return "IDLE";
        case GAME_STATE_GEN:        return "GEN";
        case GAME_STATE_PRE_SHOW:   return "PRE_SHOW";
        case GAME_STATE_SHOW_ON:    return "SHOW_ON";
        case GAME_STATE_SHOW_GAP:   return "SHOW_GAP";
        case GAME_STATE_WAIT_INPUT: return "WAIT_INPUT";
        case GAME_STATE_CHECK:      return "CHECK";
        case GAME_STATE_WIN:        return "WIN";
        case GAME_STATE_FAIL:       return "FAIL";
        default:                    return "UNKNOWN";
    }
}

/*
 * Kiem tra tu dong toan dien phan cung IP tren mạch that:
 *   1. Ghi va doc lai thanh ghi REG_CONFIG, REG_SEED.
 *   2. Chay thu 1 van 2 vong o toc do cao (Show=8ms, Gap=4ms), tu dong bat
 *      chuoi mau tu REG_STATUS va gui dap an dung qua REG_SW_INPUT -> Kiem tra WIN=1, SCORE=2.
 *   3. Chay thu 1 van va co tinh gui mau sai -> Kiem tra FAIL=1.
 */
int GameIp_SelfTest(GameIp *InstancePtr)
{
    GameIp_Config cfg_wr, cfg_rd;
    GameIp_Status st;
    u8 seq[4];
    u32 timeout;
    int r, s;

    if (InstancePtr == NULL || InstancePtr->IsReady != XIL_COMPONENT_IS_READY) {
        return XST_FAILURE;
    }

    GameIp_Reset(InstancePtr);

    /* Buoc 1: Kiem tra doc/ghi thanh ghi cau hinh */
    cfg_wr.MaxRound = 2U;
    cfg_wr.ShowMs   = 8U;
    cfg_wr.GapMs    = 4U;
    GameIp_SetConfig(InstancePtr, &cfg_wr);
    GameIp_GetConfig(InstancePtr, &cfg_rd);

    if (cfg_rd.MaxRound != 2U || cfg_rd.ShowMs != 8U || cfg_rd.GapMs != 4U) {
        return XST_FAILURE;
    }

    u32 seed_test = 0x5A3CU;
    GameIp_WriteReg(InstancePtr->BaseAddr, GAME_IP_REG_SEED_OFFSET, seed_test);
    if (GameIp_ReadReg(InstancePtr->BaseAddr, GAME_IP_REG_SEED_OFFSET) != seed_test) {
        return XST_FAILURE;
    }

    /* Buoc 2: Tu dong choi thang 2 vong qua AXI4-Lite */
    GameIp_StartWithSeed(InstancePtr, 0x1357U);

    for (r = 1; r <= 2; r++) {
        int captured = 0;
        u8  prev_act = 0U;
        timeout = 5000000UL;

        while (timeout > 0UL) {
            GameIp_GetStatus(InstancePtr, &st);
            if (st.ActiveValid && !prev_act && captured < 4) {
                seq[captured++] = st.ActiveColor;
            }
            prev_act = st.ActiveValid;
            if (st.WaitInput) {
                break;
            }
            timeout--;
        }
        if (timeout == 0UL || captured != r) {
            GameIp_Reset(InstancePtr);
            return XST_FAILURE;
        }

        for (s = 0; s < r; s++) {
            timeout = 1000000UL;
            while (timeout > 0UL) {
                GameIp_GetStatus(InstancePtr, &st);
                if (st.WaitInput) {
                    break;
                }
                timeout--;
            }
            if (timeout == 0UL) {
                GameIp_Reset(InstancePtr);
                return XST_FAILURE;
            }
            GameIp_SendColor(InstancePtr, seq[s]);
        }
    }

    GameIp_GetStatus(InstancePtr, &st);
    if (!st.Win || st.Fail || st.Score != 2U) {
        GameIp_Reset(InstancePtr);
        return XST_FAILURE;
    }

    /* Buoc 3: Co tinh gui sai mau o vong 1 -> Kiem tra co FAIL */
    GameIp_Start(InstancePtr);
    u8 first_color = 0U;
    timeout = 5000000UL;
    while (timeout > 0UL) {
        GameIp_GetStatus(InstancePtr, &st);
        if (st.ActiveValid) {
            first_color = st.ActiveColor;
        }
        if (st.WaitInput) {
            break;
        }
        timeout--;
    }
    if (timeout == 0UL) {
        GameIp_Reset(InstancePtr);
        return XST_FAILURE;
    }

    GameIp_SendColor(InstancePtr, (first_color ^ 0x03U));
    GameIp_GetStatus(InstancePtr, &st);
    if (!st.Fail || st.Win) {
        GameIp_Reset(InstancePtr);
        return XST_FAILURE;
    }

    GameIp_Reset(InstancePtr);
    return XST_SUCCESS;
}
