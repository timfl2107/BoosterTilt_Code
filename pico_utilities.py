import matplotlib.pyplot as plt
import numpy as np
import os
import ctypes
import picosdk
from collections import deque
os.environ["PATH"] += ";C:\\Program Files\\Pico Technology\\SDK\\lib"

from picosdk.ps5000a import ps5000a as ps
from picosdk.functions import adc2mV, assert_pico_ok
from picosdk.constants import PICO_STATUS

def pico_setup(V_range, n_samples, timebase, offset = 0.0, coupling = 1):

    chandle = ctypes.c_int16()

    resolution = ps.PS5000A_DEVICE_RESOLUTION["PS5000A_DR_16BIT"]
    status = ps.ps5000aOpenUnit(ctypes.byref(chandle), None, resolution)

    if status == PICO_STATUS["PICO_POWER_SUPPLY_NOT_CONNECTED"]:
        #print("No external power, switching to USB mode...")
        status = ps.ps5000aChangePowerSource(chandle, status)

    assert_pico_ok(status)
    status = ps.ps5000aSetChannel(
        chandle,
        0,  # Channel A
        1,  # enabled
        coupling,  # DC coupling
        V_range,
        offset
    )
    assert_pico_ok(status)

    timeIntervalns = ctypes.c_float()
    returnedMaxSamples = ctypes.c_int32()

    status = ps.ps5000aGetTimebase2(
        chandle,
        timebase,
        n_samples,
        ctypes.byref(timeIntervalns),
        ctypes.byref(returnedMaxSamples),
        0
    )
    assert_pico_ok(status)

    return chandle, timeIntervalns.value, returnedMaxSamples.value

def create_buffer(chandle, n_samples):
    buffer = (ctypes.c_int16 * n_samples)()
    status = ps.ps5000aSetDataBuffer(
        chandle,
        0,
        ctypes.byref(buffer),
        n_samples,
        0,
        0
    )
    assert_pico_ok(status)

    return chandle, buffer


def wait_until_ready(chandle):
    ready = ctypes.c_int16(0)
    while ready.value == 0:
        ps.ps5000aIsReady(chandle, ctypes.byref(ready))
    return

def copy_data(chandle, buffer, n_samples):
    cmaxSamples = ctypes.c_int32(n_samples)
    overflow = ctypes.c_int16()
    status = ps.ps5000aGetValues(
        chandle,
        0,
        ctypes.byref(cmaxSamples),
        0,
        0,
        0,
        ctypes.byref(overflow)
    )
    assert_pico_ok(status)
    return chandle, buffer, cmaxSamples.value, overflow.value



def pico_measurement(chandle, n_samples, timebase, V_range, n_pretrigger = 0):
    chandle, buffer = create_buffer(chandle, n_samples)

    status = ps.ps5000aRunBlock(
        chandle,
        n_pretrigger, #no. of pre-trigger samples
        n_samples - n_pretrigger,
        timebase,
        None,
        0,
        None,
        None
    )
    assert_pico_ok(status)
    wait_until_ready(chandle)

    chandle, buffer, cmaxSamples, overflow = copy_data(chandle, buffer, n_samples)
    voltage = convert_to_V(buffer, V_range)
    return chandle, voltage


def convert_to_V(buffer, v_range):
    maxADC = ctypes.c_int16(32767)
    voltage = adc2mV(buffer, v_range, maxADC)
    return np.array(voltage) 

# streaming


RANGE_MAP = {
    0: 0.01,   # 10 mV
    1: 0.02,   # 20 mV
    2: 0.05,   # 50 mV
    3: 0.1,    # 100 mV
    4: 0.2,    # 200 mV
    5: 0.5,    # 500 mV
    6: 1.0,    # 1 V
    7: 2.0,    # 2 V
    8: 5.0,    # 5 V
    9: 10.0,   # 10 V
    10: 20.0   # 20 V
}

# Data originally given in adc counts.
def adc2V(data, V_range):
    bit = 32767

    return data * RANGE_MAP[V_range] / bit


_state = {}

def setup_stream(V_range, sample_interval_ns, n_samples, coupling=1):
    """Open scope and start streaming. Call poll() repeatedly, then stop()."""
    chandle = ctypes.c_int16()

    resolution = ps.PS5000A_DEVICE_RESOLUTION["PS5000A_DR_16BIT"]
    status = ps.ps5000aOpenUnit(ctypes.byref(chandle), None, resolution)
    if status == PICO_STATUS["PICO_POWER_SUPPLY_NOT_CONNECTED"]:
        status = ps.ps5000aChangePowerSource(chandle, status)
    assert_pico_ok(status)

    status = ps.ps5000aSetChannel(chandle, 0, 1, coupling, V_range, 0)
    assert_pico_ok(status)

    buffer_len = max(n_samples * 2, 100000)
    bufferA    = (ctypes.c_int16 * buffer_len)()
    status = ps.ps5000aSetDataBuffers(chandle, 0, ctypes.byref(bufferA), None, buffer_len, 0, 0)
    assert_pico_ok(status)

    data_buffer = deque()

    def callback(handle, noOfSamples, startIndex,
                 overflow, triggerAt, triggered, autoStop, param):
        if noOfSamples > 0:
            end = startIndex + noOfSamples
            if end <= buffer_len:
                data_buffer.extend(bufferA[startIndex:end])
            else:
                data_buffer.extend(bufferA[startIndex:buffer_len])
                data_buffer.extend(bufferA[0:end - buffer_len])

    CALLBACK = ctypes.CFUNCTYPE(
        None,
        ctypes.c_int16, ctypes.c_int32, ctypes.c_uint32,
        ctypes.c_int16, ctypes.c_uint32, ctypes.c_int16,
        ctypes.c_int16, ctypes.c_void_p
    )(callback)

    sampleInterval = ctypes.c_int32(sample_interval_ns)
    status = ps.ps5000aRunStreaming(
        chandle, ctypes.byref(sampleInterval),
        ps.PS5000A_TIME_UNITS["PS5000A_NS"],
        0, n_samples * 2, 0, 1, 0, 1235000
    )
    assert_pico_ok(status)

    # Store everything needed for poll() and stop()
    _state["chandle"]      = chandle
    _state["bufferA"]      = bufferA        # keep alive
    _state["CALLBACK"]     = CALLBACK       # keep alive
    _state["data_buffer"]  = data_buffer
    _state["buffer_len"]   = buffer_len

    print(f"Streaming started: {sample_interval_ns} ns interval")


def poll():
    """Call this repeatedly from Julia to drain the SDK buffer."""
    ps.ps5000aGetStreamingLatestValues(
        _state["chandle"], _state["CALLBACK"], None
    )
    return len(_state["data_buffer"])


def stop_stream():
    """Stop streaming and return collected data."""
    chandle = _state["chandle"]
    ps.ps5000aStop(chandle)
    ps.ps5000aCloseUnit(chandle)
    result = np.array(list(_state["data_buffer"]))
    _state.clear()
    print(f"Done: {len(result)} samples")
    return result

# For measurements of 2 channels simultaneously.
def setup_2stream(V_range_A, V_range_B, sample_interval_ns, n_samples, coupling=1):
    """Open scope and start streaming on channels A and B."""
    chandle = ctypes.c_int16()

    resolution = ps.PS5000A_DEVICE_RESOLUTION["PS5000A_DR_14BIT"]
    status = ps.ps5000aOpenUnit(ctypes.byref(chandle), None, resolution)
    if status == PICO_STATUS["PICO_POWER_SUPPLY_NOT_CONNECTED"]:
        status = ps.ps5000aChangePowerSource(chandle, status)
    assert_pico_ok(status)

    # enable both channels
    status = ps.ps5000aSetChannel(chandle, 0, 1, coupling, V_range_A, 0)  # channel A
    assert_pico_ok(status)
    status = ps.ps5000aSetChannel(chandle, 1, 1, coupling, V_range_B, 0)  # channel B
    assert_pico_ok(status)

    buffer_len = max(n_samples * 2, 100000)

    bufferA = (ctypes.c_int16 * buffer_len)()
    bufferB = (ctypes.c_int16 * buffer_len)()

    status = ps.ps5000aSetDataBuffers(chandle, 0, bufferA, None, buffer_len, 0, 0)
    assert_pico_ok(status)
    status = ps.ps5000aSetDataBuffers(chandle, 1, bufferB, None, buffer_len, 0, 0)
    assert_pico_ok(status)

    data_buffer_A = deque()
    data_buffer_B = deque()

    def callback(handle, noOfSamples, startIndex,
                 overflow, triggerAt, triggered, autoStop, param):
        if noOfSamples > 0:
            end = startIndex + noOfSamples
            if end <= buffer_len:
                data_buffer_A.extend(bufferA[startIndex:end])
                data_buffer_B.extend(bufferB[startIndex:end])
            else:
                data_buffer_A.extend(bufferA[startIndex:buffer_len])
                data_buffer_A.extend(bufferA[0:end - buffer_len])
                data_buffer_B.extend(bufferB[startIndex:buffer_len])
                data_buffer_B.extend(bufferB[0:end - buffer_len])

    CALLBACK = ctypes.CFUNCTYPE(
        None,
        ctypes.c_int16, ctypes.c_int32, ctypes.c_uint32,
        ctypes.c_int16, ctypes.c_uint32, ctypes.c_int16,
        ctypes.c_int16, ctypes.c_void_p
    )(callback)

    sampleInterval = ctypes.c_int32(sample_interval_ns)
    status = ps.ps5000aRunStreaming(
        chandle, ctypes.byref(sampleInterval),
        ps.PS5000A_TIME_UNITS["PS5000A_NS"],
        0, n_samples * 2, 0, 1, 0, 17235000
    )
    assert_pico_ok(status)

    _state["chandle"]        = chandle
    _state["bufferA"]        = bufferA
    _state["bufferB"]        = bufferB
    _state["CALLBACK"]       = CALLBACK
    _state["data_buffer_A"]  = data_buffer_A
    _state["data_buffer_B"]  = data_buffer_B
    _state["buffer_len"]     = buffer_len

    print(f"Streaming started on A+B: {sample_interval_ns} ns interval")


def poll2():
    """Call this repeatedly from Julia to drain the SDK buffer."""
    ps.ps5000aGetStreamingLatestValues(
        _state["chandle"], _state["CALLBACK"], None
    )
    # return total samples collected across whichever channels are active
    if "data_buffer_A" in _state:
        return len(_state["data_buffer_A"])
    else:
        return len(_state["data_buffer"])

def stop_2stream():
    """Stop streaming and return collected data for both channels."""
    chandle = _state["chandle"]
    ps.ps5000aStop(chandle)
    ps.ps5000aCloseUnit(chandle)

    result_A = np.array(list(_state["data_buffer_A"]))
    result_B = np.array(list(_state["data_buffer_B"]))
    _state.clear()
    print(f"Done: {len(result_A)} samples per channel")
    return result_A, result_B