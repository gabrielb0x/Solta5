# func_0x1e3a4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08001e3a4) | `0x0001e3a4` |
| code size | 50 B |
| region | code I (USART3 protocol 0x1e480/0x1e9e0/0x1f600/0x1f6b4, HAL_UART_Transmit 0x23188, motor TIM1 0x22a48-0x22fac, ADC 0x1a31c/0x1e298) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x05fa0004 - other (r0)
- 0x40021400 - peripheral (r0)
- 0xe000ed00 — Cortex-M (NVIC/SCB/SysTick) (r1)

## Calls (callees)

- 0x1e3d2 (b, outside function list)
- 0x235b0 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  1e3a4:  bl #0x235b0                       -> 0x235b0 (outside function list)
  1e3a8:  ldr r0, [pc, #0x2c]               -> peripheral
  1e3aa:  ldr r1, [r0]                      
  1e3ac:  movs r2, #0xc                     
  1e3ae:  bics r1, r2                       
  1e3b0:  str r1, [r0]                      
  1e3b2:  ldr r1, [r0]                      
  1e3b4:  movs r2, #0xff                    
  1e3b6:  adds r2, #0xf1                    
  1e3b8:  bics r1, r2                       
  1e3ba:  str r1, [r0]                      
  1e3bc:  ldr r1, [r0]                      
  1e3be:  movs r2, #1                       
  1e3c0:  orrs r1, r2                       
  1e3c2:  str r1, [r0]                      
  1e3c4:  dsb sy                            
  1e3c8:  ldr r1, [pc, #0x14]               -> Cortex-M (NVIC/SCB/SysTick)
  1e3ca:  ldr r0, [pc, #0x10]               
  1e3cc:  str r0, [r1, #0xc]                
  1e3ce:  dsb sy                            
  1e3d2:  nop                               
  1e3d4:  b #0x1e3d2                        -> 0x1e3d2 (outside function list)
  ; --- literal pool @0x1e3d8 (3 words) - OUTSIDE function bounds ---
  1e3d8:  .word 0x40021400  ; peripheral
  1e3dc:  .word 0x05fa0004
  1e3e0:  .word 0xe000ed00  ; Cortex-M (NVIC/SCB/SysTick)
```
