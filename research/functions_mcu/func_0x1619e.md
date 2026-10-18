# func_0x1619e

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08001619e) | `0x0001619e` |
| code size | 40 B |
| region | code G |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x161ba (b, outside function list)
- 0x161be (b, outside function list)

## Callers (callers / xrefs)

- `func_0x1736a` (bl @0x00017396)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x161b8..0x161ba` (2 B); targets from: 0x161b2
- `0x161ba..0x161be` (4 B); targets from: 0x161b6
- `0x161be..0x161c6` (8 B); targets from: 0x161aa

## Disassembly

```asm
  1619e:  push {r4, r5, r6, r7, lr}         
  161a0:  mov r4, r0                        
  161a2:  mov r5, r1                        
  161a4:  mov r1, r2                        
  161a6:  movs r0, #0                       
  161a8:  mov r6, r3                        
  161aa:  b #0x161be                        -> 0x161be (outside function list)
  161ac:  ldr.w r7, [r5, r1, lsl #2]        
  161b0:  cmp r7, r4                        
  161b2:  ble #0x161b8                      
  161b4:  mov r6, r1                        
  161b6:  b #0x161ba                        -> 0x161ba (outside function list)
  161b8:  mov r0, r1                        
  161ba:  adds r7, r6, r0                   
  161bc:  lsrs r1, r7, #1                   
  161be:  subs r7, r6, r0                   
  161c0:  cmp r7, #1                        
  161c2:  bhi #0x161ac                      
  161c4:  pop {r4, r5, r6, r7, pc}          
```
