
#ifndef MY_IP_DC_H
#define MY_IP_DC_H


/****************** Include Files ********************/
#include "xil_types.h"
#include "xstatus.h"
#include "xil_io.h"

#define MY_IP_DC_S00_AXI_SLV_REG0_OFFSET 0
#define MY_IP_DC_S00_AXI_SLV_REG1_OFFSET 4
#define MY_IP_DC_S00_AXI_SLV_REG2_OFFSET 8
#define MY_IP_DC_S00_AXI_SLV_REG3_OFFSET 12
#define MY_IP_DC_S00_AXI_SLV_REG4_OFFSET 16
#define MY_IP_DC_S00_AXI_SLV_REG5_OFFSET 20
#define MY_IP_DC_S00_AXI_SLV_REG6_OFFSET 24
#define MY_IP_DC_S00_AXI_SLV_REG7_OFFSET 28

/* Register map (Option B: software writes clock ticks, no hardware divider) */
#define MY_IP_DC_CTRL_OFFSET           0x00  /* bit0: 1 = PWM held in reset          */
#define MY_IP_DC_DIR_OFFSET            0x04  /* bit0: H-bridge direction             */
#define MY_IP_DC_REG2_OFFSET           0x08  /* general purpose read/write register  */
#define MY_IP_DC_PERIOD_TICKS_OFFSET   0x0C  /* clk cycles per PWM period (31 bit)   */
#define MY_IP_DC_STATUS_OFFSET         0x10  /* bit0: duty input > 100 (read only)   */
#define MY_IP_DC_TICKS_PER_PCT_OFFSET  0x14  /* clk cycles per 1 % duty (24 bit)     */


/**************************** Type Definitions *****************************/
/**
 *
 * Write a value to a MY_IP_DC register. A 32 bit write is performed.
 * If the component is implemented in a smaller width, only the least
 * significant data is written.
 *
 * @param   BaseAddress is the base address of the MY_IP_DCdevice.
 * @param   RegOffset is the register offset from the base to write to.
 * @param   Data is the data written to the register.
 *
 * @return  None.
 *
 * @note
 * C-style signature:
 * 	void MY_IP_DC_mWriteReg(u32 BaseAddress, unsigned RegOffset, u32 Data)
 *
 */
#define MY_IP_DC_mWriteReg(BaseAddress, RegOffset, Data) \
  	Xil_Out32((BaseAddress) + (RegOffset), (u32)(Data))

/**
 *
 * Read a value from a MY_IP_DC register. A 32 bit read is performed.
 * If the component is implemented in a smaller width, only the least
 * significant data is read from the register. The most significant data
 * will be read as 0.
 *
 * @param   BaseAddress is the base address of the MY_IP_DC device.
 * @param   RegOffset is the register offset from the base to write to.
 *
 * @return  Data is the data from the register.
 *
 * @note
 * C-style signature:
 * 	u32 MY_IP_DC_mReadReg(u32 BaseAddress, unsigned RegOffset)
 *
 */
#define MY_IP_DC_mReadReg(BaseAddress, RegOffset) \
    Xil_In32((BaseAddress) + (RegOffset))

/**
 * Set the PWM frequency. The duty (0..100 %) comes from the hardware port.
 * PERIOD_TICKS = 100 * TICKS_PER_PCT, so 100 % duty is exactly one period.
 * The frequency is rounded to the nearest value the clock allows.
 * Example: clk_hz = 100000000, freq_hz = 20000 -> 50 ticks/%, 5000 ticks.
 * freq_hz = 0 stops the PWM (output low).
 */
static inline void MY_IP_DC_SetFrequency(UINTPTR BaseAddress, u32 clk_hz, u32 freq_hz)
{
    u32 tpp = 0;
    if (freq_hz != 0) {
        tpp = (clk_hz + (freq_hz * 50u)) / (freq_hz * 100u); /* rounded */
        if (tpp > 0xFFFFFFu) tpp = 0xFFFFFFu;                /* 24-bit field */
    }
    Xil_Out32(BaseAddress + MY_IP_DC_TICKS_PER_PCT_OFFSET, tpp);
    Xil_Out32(BaseAddress + MY_IP_DC_PERIOD_TICKS_OFFSET, tpp * 100u);
}

/************************** Function Prototypes ****************************/
/**
 *
 * Run a self-test on the driver/device. Note this may be a destructive test if
 * resets of the device are performed.
 *
 * If the hardware system is not built correctly, this function may never
 * return to the caller.
 *
 * @param   baseaddr_p is the base address of the MY_IP_DC instance to be worked on.
 *
 * @return
 *
 *    - XST_SUCCESS   if all self-test code passed
 *    - XST_FAILURE   if any self-test code failed
 *
 * @note    Caching must be turned off for this function to work.
 * @note    Self test may fail if data memory and device are not on the same bus.
 *
 */
XStatus MY_IP_DC_Reg_SelfTest(void * baseaddr_p);

#endif // MY_IP_DC_H
