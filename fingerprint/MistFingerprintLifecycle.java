// SPDX-License-Identifier: Apache-2.0

package com.android.server.mist;

import android.content.Context;
import android.hardware.biometrics.BiometricStateListener;
import android.hardware.fingerprint.FingerprintManager;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.IBinder;
import android.os.Parcel;
import android.os.RemoteException;
import android.os.ServiceManager;
import android.util.Slog;

import com.android.server.SystemService;

/** Supplies the stock Mist optical FOD engine with the fingerprint operation lifecycle. */
public final class MistFingerprintLifecycle extends SystemService {
    private static final String TAG = "MistFingerprintLifecycle";
    private static final String DESCRIPTOR =
            "vendor.xiaomi.hardware.fingerprintextension.IXiaomiFingerprint";
    private static final String INSTANCE = DESCRIPTOR + "/default";
    // extCmd is the first transaction in the stock Mist fingerprint extension.
    private static final int TRANSACTION_EXT_CMD = IBinder.FIRST_CALL_TRANSACTION;
    private static final int COMMAND_FOD_UI_ACTIVE = 1;
    private static final int COMMAND_FINGERPRINT_STATE = 4;
    private static final int IDLE = 0;
    private static final int ENROLL_START = 1;
    private static final int ENROLL_STOP = 2;
    private static final int AUTH_START = 3;
    private static final int AUTH_STOP = 4;
    private static final long RETRY_MS = 500;

    private Handler mHandler;
    // Accessed only on the worker thread. A replacement HAL starts idle.
    private IBinder mAppliedHal;
    private int mAppliedState = IDLE;
    private boolean mTouchEnabled;
    private int mDesiredState = IDLE;
    private final Runnable mSyncState = this::syncState;

    public MistFingerprintLifecycle(Context context) {
        super(context);
    }

    @Override
    public void onStart() {
        final HandlerThread worker = new HandlerThread(TAG);
        worker.start();
        mHandler = new Handler(worker.getLooper());
    }

    @Override
    public void onBootPhase(int phase) {
        if (phase != PHASE_DEVICE_SPECIFIC_SERVICES_READY) {
            return;
        }
        final FingerprintManager manager = getContext().getSystemService(FingerprintManager.class);
        if (manager == null) {
            Slog.w(TAG, "Fingerprint service is unavailable");
            return;
        }
        manager.registerBiometricStateListener(new BiometricStateListener() {
            @Override
            public void onStateChanged(int state) {
                final int desired = switch (state) {
                    case STATE_ENROLLING -> ENROLL_START;
                    case STATE_KEYGUARD_AUTH, STATE_BP_AUTH, STATE_AUTH_OTHER -> AUTH_START;
                    default -> IDLE;
                };
                mHandler.post(() -> {
                    mDesiredState = desired;
                    mHandler.removeCallbacks(mSyncState);
                    syncState();
                });
            }
        });
    }

    private void syncState() {
        final IBinder hal = ServiceManager.checkService(INSTANCE);
        if (hal != mAppliedHal) {
            mAppliedHal = hal;
            mAppliedState = IDLE;
            mTouchEnabled = false;
            if (hal != null) {
                try {
                    hal.linkToDeath(() -> mHandler.post(() -> syncState()), 0);
                } catch (RemoteException e) {
                    mAppliedHal = null;
                    mHandler.postDelayed(mSyncState, RETRY_MS);
                    return;
                }
            }
        }
        final boolean enableTouch = mDesiredState != IDLE;
        if (mDesiredState == mAppliedState && mTouchEnabled == enableTouch) {
            return;
        }
        if (hal == null) {
            mHandler.postDelayed(mSyncState, RETRY_MS);
            return;
        }

        // Stop the old operation before starting a different one. The HAL clears
        // illumination and touchscreen mode as part of the stock stop command.
        try {
            if (mDesiredState != mAppliedState) {
                if (mAppliedState != IDLE) {
                    sendCommand(hal, COMMAND_FINGERPRINT_STATE,
                            mAppliedState == ENROLL_START ? ENROLL_STOP : AUTH_STOP);
                    mAppliedState = IDLE;
                }
                if (mDesiredState != IDLE) {
                    sendCommand(hal, COMMAND_FINGERPRINT_STATE, mDesiredState);
                    mAppliedState = mDesiredState;
                }
            }
            // The stock engine also gates touch reporting on the FOD UI state.
            if (enableTouch != mTouchEnabled) {
                sendCommand(hal, COMMAND_FOD_UI_ACTIVE, enableTouch ? 1 : 0);
                mTouchEnabled = enableTouch;
            }
        } catch (RemoteException | RuntimeException e) {
            Slog.w(TAG, "Could not update FOD operation state", e);
            mHandler.postDelayed(mSyncState, RETRY_MS);
        }
    }

    private static void sendCommand(IBinder hal, int command, int value) throws RemoteException {
        final Parcel data = Parcel.obtain(hal);
        final Parcel reply = Parcel.obtain();
        try {
            data.writeInterfaceToken(DESCRIPTOR);
            data.writeInt(command);
            data.writeInt(value);
            if (!hal.transact(TRANSACTION_EXT_CMD, data, reply, 0)) {
                throw new RemoteException("Fingerprint extension rejected extCmd");
            }
            reply.readException();
            final int result = reply.readInt();
            if (result != 0) {
                throw new RemoteException("Fingerprint extension returned " + result);
            }
            Slog.d(TAG, "FOD command " + command + " value " + value);
        } finally {
            reply.recycle();
            data.recycle();
        }
    }
}
