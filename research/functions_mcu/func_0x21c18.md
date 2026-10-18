# func_0x21c18

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080021c18) | `0x00021c18` |
| code size | 34 B |
| region | code I (USART3 protocol 0x1e480/0x1e9e0/0x1f600/0x1f6b4, HAL_UART_Transmit 0x23188, motor TIM1 0x22a48-0x22fac, ADC 0x1a31c/0x1e298) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00002710 - data @0x02710 (r1)
- 0x20000004 — RAM (r0)

## Calls (callees)

- 0x19968 (bl, outside function list)
- 0x1e2c8 (bl, outside function list)
- `func_0x21b84` (0x00021b84, bl)

## Callers (callers / xrefs)

- `func_0x22274` (bl @0x00022582)


## Disassembly

```asm
  21c18:  push {r4, lr}                     
  21c1a:  mov r4, r0                        
  21c1c:  ldr r0, [pc, #0x20]               -> RAM
  21c1e:  ldr r1, [pc, #0x1c]               -> data @0x02710
  21c20:  ldr r0, [r0]                      
  21c22:  bl #0x19968                       -> 0x19968 (outside function list)
  21c26:  bl #0x1e2c8                       -> 0x1e2c8 (outside function list)
  21c2a:  cmp r4, #3                        
  21c2c:  beq #0x21c38                      
  21c2e:  movs r0, #0                       
  21c30:  mov r1, r4                        
  21c32:  mvns r0, r0                       
  21c34:  bl #0x21b84                       -> func_0x21b84
  21c38:  pop {r4, pc}                      
  ; --- literal pool @0x21c3c (2 words) - OUTSIDE function bounds ---
  21c3c:  .word 0x00002710  ; data @0x02710
  21c40:  .word 0x20000004  ; RAM
```
